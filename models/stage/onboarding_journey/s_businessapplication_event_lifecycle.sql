{{ config(materialized="table", schema="stage") }}

-- Event lifecycle of an onboarding journey business application: one row per event that happened to a business application.
-- Purpose: analysts studying how business applications move through their steps, including non-linear flows.
-- Grain: one occurrence of one event (event_name + the id of the event model row); stated by id.
-- This is the union of all events of the business application entity. It is not a current-state model and
-- not a spine: every occurrence is kept (row_number = 1 only removes duplicate deliveries), so a business
-- application with two approvals has two approved rows. most_recent_sequence is not used.
-- The model has only the columns that most events share. Details of one event are in its event model;
-- the current state of the business application is in s_businessapplication.
-- flow_id is application_flow_id, which every business application event carries.
-- actor_id and actor_type are null for started and submitted, which have no actor.
with

    businessapplication_started as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_startedv1") }}
        where row_number = 1
    ),

    businessapplication_submitted as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_submittedv1") }}
        where row_number = 1
    ),

    businessapplication_approved as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_approvedv1") }}
        where row_number = 1
    ),

    businessapplication_rejected as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_rejectedv1") }}
        where row_number = 1
    ),

    businessapplication_cancelled as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_cancelledv1") }}
        where row_number = 1
    ),

    businessapplication_events as (
        select
            'started' as event_name,
            id as event_id,
            businessapplication_id,
            application_flow_id as flow_id,
            happened_at,
            cast(null as varchar) as actor_id,
            cast(null as varchar) as actor_type
        from businessapplication_started

        union all

        select
            'submitted' as event_name,
            id as event_id,
            businessapplication_id,
            application_flow_id as flow_id,
            happened_at,
            cast(null as varchar) as actor_id,
            cast(null as varchar) as actor_type
        from businessapplication_submitted

        union all

        select
            'approved' as event_name,
            id as event_id,
            businessapplication_id,
            application_flow_id as flow_id,
            happened_at,
            actor_id,
            actor_type
        from businessapplication_approved

        union all

        select
            'rejected' as event_name,
            id as event_id,
            businessapplication_id,
            application_flow_id as flow_id,
            happened_at,
            actor_id,
            actor_type
        from businessapplication_rejected

        union all

        select
            'cancelled' as event_name,
            id as event_id,
            businessapplication_id,
            application_flow_id as flow_id,
            happened_at,
            actor_id,
            actor_type
        from businessapplication_cancelled
    ),

    businessapplication_lifecycle as (
        select
            {{ generate_surrogate_key(["event_name", "event_id"]) }} as id,  -- grain: one occurrence of one event
            businessapplication_id,
            event_name,
            flow_id,
            happened_at,
            actor_id,
            actor_type
        from businessapplication_events
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            businessapplication_id,
            event_name,
            flow_id,
            happened_at,
            actor_id,
            actor_type
        from businessapplication_lifecycle
    )

select *
from final

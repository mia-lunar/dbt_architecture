{{ config(materialized="table", schema="stage") }}

-- Event lifecycle of an onboarding journey application: one row per event that happened to an application.
-- Purpose: analysts studying how applications move through their steps, including non-linear flows.
-- Grain: one occurrence of one event (event_name + the id of the event model row); stated by id.
-- This is the union of all events of the application entity. It is not a current-state model and
-- not a spine: every occurrence is kept (row_number = 1 only removes duplicate deliveries), so an application
-- with two approvals has two approved rows. most_recent_sequence is not used.
-- The model has only the columns that most events share. Details of one event are in its event model;
-- the current state of the application is in s_application.
-- actor_id and actor_type are null for started and submitted, which have no actor.
with

    application_started as (
        select *
        from {{ ref("e_onboarding_journey_application_startedv1") }}
        where row_number = 1
    ),

    application_submitted as (
        select *
        from {{ ref("e_onboarding_journey_application_submittedv1") }}
        where row_number = 1
    ),

    application_approved as (
        select *
        from {{ ref("e_onboarding_journey_application_approvedv1") }}
        where row_number = 1
    ),

    application_rejected as (
        select *
        from {{ ref("e_onboarding_journey_application_rejectedv2") }}
        where row_number = 1
    ),

    application_cancelled as (
        select *
        from {{ ref("e_onboarding_journey_application_cancelledv1") }}
        where row_number = 1
    ),

    application_events as (
        select
            'started' as event_name,
            id as event_id,
            application_id,
            happened_at,
            cast(null as varchar) as actor_id,
            cast(null as varchar) as actor_type
        from application_started

        union all

        select
            'submitted' as event_name,
            id as event_id,
            application_id,
            happened_at,
            cast(null as varchar) as actor_id,
            cast(null as varchar) as actor_type
        from application_submitted

        union all

        select
            'approved' as event_name,
            id as event_id,
            application_id,
            happened_at,
            actor_id,
            actor_type
        from application_approved

        union all

        select
            'rejected' as event_name,
            id as event_id,
            application_id,
            happened_at,
            actor_id,
            actor_type
        from application_rejected

        union all

        select
            'cancelled' as event_name,
            id as event_id,
            application_id,
            happened_at,
            actor_id,
            actor_type
        from application_cancelled
    ),

    application_lifecycle as (
        select
            {{ generate_surrogate_key(["event_name", "event_id"]) }} as id,  -- grain: one occurrence of one event
            application_id,
            event_name,
            happened_at,
            actor_id,
            actor_type
        from application_events
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            application_id,
            event_name,
            happened_at,
            actor_id,
            actor_type
        from application_lifecycle
    )

select *
from final

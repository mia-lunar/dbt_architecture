{{ config(materialized="table", schema="stage") }}

-- Event lifecycle of a consumer onboarding: one row per event that happened to a consumer onboarding.
-- Purpose: analysts studying how consumer onboardings move through their steps, including non-linear flows.
-- Grain: one occurrence of one event (event_name + the id of the event model row); stated by id.
-- This is the union of all events of the consumer onboarding entity. It is not a current-state model and
-- not a spine: every occurrence is kept (row_number = 1 only removes duplicate deliveries), so an onboarding
-- redone twice has two redo rows. most_recent_sequence is not used.
-- The model has only the columns that most events share. Details of one event are in its event model;
-- the current state of the onboarding is in s_consumer_onboarding.
-- flow_id is only set for the started event; initiation_type is null for the events that do not have one.
with

    consumer_onboarding_started as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingstartedevent") }}
        where row_number = 1
    ),

    consumer_onboarding_submitted as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingsubmittedevent") }}
        where row_number = 1
    ),

    consumer_onboarding_approved as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingapprovedevent") }}
        where row_number = 1
    ),

    consumer_onboarding_rejected as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingrejectevent") }}
        where row_number = 1
    ),

    consumer_onboarding_redo as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingredoevent") }}
        where row_number = 1
    ),

    product_plan_selection_updated as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_productplanselectionupdatedevent") }}
        where row_number = 1
    ),

    consumer_onboarding_events as (
        select
            'started' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            flow_id,
            cast(null as varchar) as initiation_type
        from consumer_onboarding_started

        union all

        select
            'submitted' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            cast(null as varchar) as initiation_type
        from consumer_onboarding_submitted

        union all

        select
            'approved' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            initiation_type
        from consumer_onboarding_approved

        union all

        select
            'rejected' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            initiation_type
        from consumer_onboarding_rejected

        union all

        select
            'redo' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            initiation_type
        from consumer_onboarding_redo

        union all

        select
            'product_plan_selection_updated' as event_name,
            id as event_id,
            consumer_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            cast(null as varchar) as initiation_type
        from product_plan_selection_updated
    ),

    consumer_onboarding_lifecycle as (
        select
            {{ generate_surrogate_key(["event_name", "event_id"]) }} as id,  -- grain: one occurrence of one event
            consumer_onboarding_id,
            event_name,
            happened_at,
            flow_id,
            initiation_type
        from consumer_onboarding_events
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            consumer_onboarding_id,
            event_name,
            happened_at,
            flow_id,
            initiation_type
        from consumer_onboarding_lifecycle
    )

select *
from final

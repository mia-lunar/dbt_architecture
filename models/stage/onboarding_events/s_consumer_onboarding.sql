{{ config(materialized="table", schema="stage") }}

-- Current state of a consumer onboarding: one row per consumer onboarding.
-- Grain: consumer_onboarding_id
-- The onboardings are taken from ConsumerOnboardingStarted. This assumes the started event holds every
-- consumer_onboarding_id; the relationship tests from the other consumer onboarding events to it check this.
-- user_relation_id, country_code, device_id, flow_id and started_at come from ConsumerOnboardingStarted.
-- private_party_id and identity_id come from ConsumerOnboardingSubmitted (the started event has no party).
-- Each other attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <event>_at is the time of that event.
-- The redo screens are a list and belong in a separate unnested model.
with

    consumer_onboarding_started as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingstartedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    consumer_onboarding_submitted as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingsubmittedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    consumer_onboarding_approved as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    consumer_onboarding_rejected as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingrejectevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    consumer_onboarding_redo as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_consumeronboardingredoevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    product_plan_selection_updated as (
        select *
        from {{ ref("e_onboarding_events_consumer_onboarding_productplanselectionupdatedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    consumer_onboarding_dimension as (
        select
            consumer_onboarding_started.consumer_onboarding_id,
            consumer_onboarding_started.user_relation_id,
            consumer_onboarding_submitted.private_party_id,
            consumer_onboarding_submitted.identity_id,
            consumer_onboarding_started.country_code,
            consumer_onboarding_started.device_id,
            consumer_onboarding_started.flow_id,
            consumer_onboarding_started.happened_at as started_at,
            consumer_onboarding_submitted.happened_at as submitted_at,
            consumer_onboarding_approved.happened_at as approved_at,
            consumer_onboarding_approved.approved_by,
            consumer_onboarding_approved.initiation_type as approval_initiation_type,
            consumer_onboarding_rejected.happened_at as rejected_at,
            consumer_onboarding_rejected.rejected_by,
            consumer_onboarding_rejected.initiation_type as rejection_initiation_type,
            consumer_onboarding_rejected.reason as rejection_reason,
            consumer_onboarding_rejected.message as rejection_message,
            consumer_onboarding_rejected.internal_reason as rejection_internal_reason,
            consumer_onboarding_rejected.internal_message as rejection_internal_message,
            consumer_onboarding_redo.happened_at as redo_at,
            consumer_onboarding_redo.redo_by,
            consumer_onboarding_redo.initiation_type as redo_initiation_type,
            consumer_onboarding_redo.reason as redo_reason,
            consumer_onboarding_redo.message as redo_message,
            product_plan_selection_updated.selected_product_plan_identifier,
            product_plan_selection_updated.default_selected_product_plan_identifier,
            product_plan_selection_updated.promo_code,
            product_plan_selection_updated.happened_at as product_plan_selection_updated_at
        from consumer_onboarding_started
        left join consumer_onboarding_submitted
            on consumer_onboarding_started.consumer_onboarding_id = consumer_onboarding_submitted.consumer_onboarding_id
        left join consumer_onboarding_approved
            on consumer_onboarding_started.consumer_onboarding_id = consumer_onboarding_approved.consumer_onboarding_id
        left join consumer_onboarding_rejected
            on consumer_onboarding_started.consumer_onboarding_id = consumer_onboarding_rejected.consumer_onboarding_id
        left join consumer_onboarding_redo
            on consumer_onboarding_started.consumer_onboarding_id = consumer_onboarding_redo.consumer_onboarding_id
        left join product_plan_selection_updated
            on consumer_onboarding_started.consumer_onboarding_id = product_plan_selection_updated.consumer_onboarding_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            consumer_onboarding_id,
            user_relation_id,
            private_party_id,
            identity_id,
            country_code,
            device_id,
            flow_id,
            started_at,
            submitted_at,
            approved_at,
            approved_by,
            approval_initiation_type,
            rejected_at,
            rejected_by,
            rejection_initiation_type,
            rejection_reason,
            rejection_message,
            rejection_internal_reason,
            rejection_internal_message,
            redo_at,
            redo_by,
            redo_initiation_type,
            redo_reason,
            redo_message,
            selected_product_plan_identifier,
            default_selected_product_plan_identifier,
            promo_code,
            product_plan_selection_updated_at
        from consumer_onboarding_dimension
    )

select *
from final

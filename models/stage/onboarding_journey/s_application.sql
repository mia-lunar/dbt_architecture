{{ config(materialized="table", schema="stage") }}

-- Current state of an onboarding journey application: one row per application.
-- Grain: application_id
-- The applications are taken from StartedV1. This assumes the started event holds every application_id;
-- the relationship tests from the other application events to StartedV1 check this.
-- The subject, application type, entry channel and started_at come from StartedV1.
-- case_id is taken from SubmittedV1 and falls back to StartedV1, because the case id may be empty on early events.
-- Each other attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <event>_at is the time of that event.
-- The started metadata is a list and belongs in a separate unnested model.
with

    application_started as (
        select *
        from {{ ref("e_onboarding_journey_application_startedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    application_submitted as (
        select *
        from {{ ref("e_onboarding_journey_application_submittedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    application_approved as (
        select *
        from {{ ref("e_onboarding_journey_application_approvedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    application_rejected as (
        select *
        from {{ ref("e_onboarding_journey_application_rejectedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    application_cancelled as (
        select *
        from {{ ref("e_onboarding_journey_application_cancelledv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    application_dimension as (
        select
            application_started.application_id,
            application_started.application_subject_id as subject_id,
            application_started.application_subject_type as subject_type,
            application_started.application_application_type_type as application_type,
            application_started.application_application_type_country_code as country_code,
            coalesce(application_submitted.application_case_id, application_started.application_case_id) as case_id,
            application_started.application_entry_channel as entry_channel,
            application_started.happened_at as started_at,
            application_submitted.happened_at as submitted_at,
            application_approved.happened_at as approved_at,
            application_approved.actor_id as approval_actor_id,
            application_approved.actor_type as approval_actor_type,
            application_rejected.happened_at as rejected_at,
            application_rejected.actor_id as rejection_actor_id,
            application_rejected.actor_type as rejection_actor_type,
            application_rejected.code as rejection_code,
            application_rejected.category as rejection_category,
            application_rejected.reason as rejection_reason,
            application_rejected.message as rejection_message,
            application_cancelled.happened_at as cancelled_at,
            application_cancelled.actor_id as cancellation_actor_id,
            application_cancelled.actor_type as cancellation_actor_type,
            application_cancelled.reason as cancellation_reason
        from application_started
        left join application_submitted
            on application_started.application_id = application_submitted.application_id
        left join application_approved
            on application_started.application_id = application_approved.application_id
        left join application_rejected
            on application_started.application_id = application_rejected.application_id
        left join application_cancelled
            on application_started.application_id = application_cancelled.application_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            application_id,
            subject_id,
            subject_type,
            application_type,
            country_code,
            case_id,
            entry_channel,
            started_at,
            submitted_at,
            approved_at,
            approval_actor_id,
            approval_actor_type,
            rejected_at,
            rejection_actor_id,
            rejection_actor_type,
            rejection_code,
            rejection_category,
            rejection_reason,
            rejection_message,
            cancelled_at,
            cancellation_actor_id,
            cancellation_actor_type,
            cancellation_reason
        from application_dimension
    )

select *
from final

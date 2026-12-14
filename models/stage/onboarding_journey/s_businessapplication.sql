{{ config(materialized="table", schema="stage") }}

-- Current state of an onboarding journey business application: one row per business application.
-- Grain: businessapplication_id
-- The business applications are taken from StartedV1. This assumes the started event holds every
-- businessapplication_id; the relationship tests from the other business application events to StartedV1 check this.
-- The subject, application type, flow and started_at come from StartedV1. application_flow_id is renamed to
-- application_id: it is the entity id of the application events (see s_application).
-- case_id is taken from SubmittedV1 and falls back to StartedV1, because the case id may be empty on early events.
-- StartedV1 has no organisation subject, so the organisation subject comes from SubmittedV1.
-- Each other attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <event>_at is the time of that event.
with

    businessapplication_started as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_startedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    businessapplication_submitted as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_submittedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    businessapplication_approved as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_approvedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    businessapplication_rejected as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_rejectedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    businessapplication_cancelled as (
        select *
        from {{ ref("e_onboarding_journey_businessapplication_cancelledv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    businessapplication_dimension as (
        select
            businessapplication_started.businessapplication_id,
            businessapplication_started.application_flow_id as application_id,
            businessapplication_started.application_subject_id as subject_id,
            businessapplication_started.application_subject_type as subject_type,
            businessapplication_started.application_subject_country_code as subject_country_code,
            businessapplication_submitted.organisation_subject_id,
            businessapplication_submitted.organisation_subject_country_code,
            businessapplication_started.application_application_type_type as application_type,
            businessapplication_started.application_application_type_country_code as country_code,
            coalesce(
                businessapplication_submitted.application_case_id, businessapplication_started.application_case_id
            ) as case_id,
            businessapplication_started.happened_at as started_at,
            businessapplication_submitted.happened_at as submitted_at,
            businessapplication_approved.happened_at as approved_at,
            businessapplication_approved.actor_id as approval_actor_id,
            businessapplication_approved.actor_type as approval_actor_type,
            businessapplication_rejected.happened_at as rejected_at,
            businessapplication_rejected.actor_id as rejection_actor_id,
            businessapplication_rejected.actor_type as rejection_actor_type,
            businessapplication_rejected.reason as rejection_reason,
            businessapplication_rejected.message as rejection_message,
            businessapplication_cancelled.happened_at as cancelled_at,
            businessapplication_cancelled.actor_id as cancellation_actor_id,
            businessapplication_cancelled.actor_type as cancellation_actor_type,
            businessapplication_cancelled.reason as cancellation_reason
        from businessapplication_started
        left join businessapplication_submitted
            on businessapplication_started.businessapplication_id = businessapplication_submitted.businessapplication_id
        left join businessapplication_approved
            on businessapplication_started.businessapplication_id = businessapplication_approved.businessapplication_id
        left join businessapplication_rejected
            on businessapplication_started.businessapplication_id = businessapplication_rejected.businessapplication_id
        left join businessapplication_cancelled
            on businessapplication_started.businessapplication_id = businessapplication_cancelled.businessapplication_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            businessapplication_id,
            application_id,
            subject_id,
            subject_type,
            subject_country_code,
            organisation_subject_id,
            organisation_subject_country_code,
            application_type,
            country_code,
            case_id,
            started_at,
            submitted_at,
            approved_at,
            approval_actor_id,
            approval_actor_type,
            rejected_at,
            rejection_actor_id,
            rejection_actor_type,
            rejection_reason,
            rejection_message,
            cancelled_at,
            cancellation_actor_id,
            cancellation_actor_type,
            cancellation_reason
        from businessapplication_dimension
    )

select *
from final

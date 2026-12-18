{{ config(materialized="table", schema="stage") }}

-- Current state of a counterparty screening: one row per screening.
-- Grain: screening_id
-- The screenings are taken from CreatedV2. This assumes CreatedV2 holds every screening_id;
-- the relationship tests from the other screening events to CreatedV2 check this.
-- The screening attributes (account owner, transfer, screening type and origin) come from CreatedV2.
-- Each status and assessment is folded in as a single value from its own event (row_number = 1 and
-- most_recent_sequence): handling (HandlingStartedV1), confirmation (ConfirmedV2 and
-- ConfirmationAssessmentAddedV2), rejection (RejectedV2 and RejectionAssessmentAddedV2) and cancellation (CancelledV2).
-- The list of matches (MatchesRegisteredV2) is an array and is in s_counterparty_screening_matches_unnested.
with

    screening_created as (
        select *
        from {{ ref("e_counterparty_screening_screening_createdv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_handling_started as (
        select *
        from {{ ref("e_counterparty_screening_screening_handlingstartedv1") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_confirmed as (
        select *
        from {{ ref("e_counterparty_screening_screening_confirmedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_confirmation_assessment_added as (
        select *
        from {{ ref("e_counterparty_screening_screening_confirmationassessmentaddedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_rejected as (
        select *
        from {{ ref("e_counterparty_screening_screening_rejectedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_rejection_assessment_added as (
        select *
        from {{ ref("e_counterparty_screening_screening_rejectionassessmentaddedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_cancelled as (
        select *
        from {{ ref("e_counterparty_screening_screening_cancelledv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    screening_dimension as (
        select
            screening_created.screening_id,
            screening_created.screening_account_owner_id,
            screening_created.screening_transfer_id,
            screening_created.screening_screening_type,
            screening_created.screening_origin_domain,
            screening_created.screening_origin_entity_type,
            screening_created.screening_origin_entity_id,
            screening_created.happened_at as created_at,
            screening_handling_started.user_email as handling_user_email,
            screening_handling_started.happened_at as handling_started_at,
            screening_confirmed.happened_at as confirmed_at,
            screening_confirmation_assessment_added.reason as confirmation_reason,
            screening_confirmation_assessment_added.user_email as confirmation_user_email,
            screening_confirmation_assessment_added.happened_at as confirmation_assessment_at,
            screening_rejected.happened_at as rejected_at,
            screening_rejection_assessment_added.reason as rejection_reason,
            screening_rejection_assessment_added.user_email as rejection_user_email,
            screening_rejection_assessment_added.happened_at as rejection_assessment_at,
            screening_cancelled.happened_at as cancelled_at
        from screening_created
        left join screening_handling_started
            on screening_created.screening_id = screening_handling_started.screening_id
        left join screening_confirmed
            on screening_created.screening_id = screening_confirmed.screening_id
        left join screening_confirmation_assessment_added
            on screening_created.screening_id = screening_confirmation_assessment_added.screening_id
        left join screening_rejected
            on screening_created.screening_id = screening_rejected.screening_id
        left join screening_rejection_assessment_added
            on screening_created.screening_id = screening_rejection_assessment_added.screening_id
        left join screening_cancelled
            on screening_created.screening_id = screening_cancelled.screening_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            screening_id,
            screening_account_owner_id,
            screening_transfer_id,
            screening_screening_type,
            screening_origin_domain,
            screening_origin_entity_type,
            screening_origin_entity_id,
            created_at,
            handling_user_email,
            handling_started_at,
            confirmed_at,
            confirmation_reason,
            confirmation_user_email,
            confirmation_assessment_at,
            rejected_at,
            rejection_reason,
            rejection_user_email,
            rejection_assessment_at,
            cancelled_at
        from screening_dimension
    )

select *
from final

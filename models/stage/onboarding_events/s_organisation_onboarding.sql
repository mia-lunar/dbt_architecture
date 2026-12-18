{{ config(materialized="table", schema="stage") }}

-- Current state of an organisation onboarding: one row per organisation onboarding.
-- Grain: organisation_onboarding_id
-- The onboardings are taken from OrganisationOnboardingStarted, the first event of the entity. This assumes the
-- started event holds every organisation_onboarding_id; the relationship tests from the other organisation
-- onboarding events to it check this.
-- user_id, country_code, device_id, device_os, flow_id, flow_subtype and started_at come from OrganisationOnboardingStarted.
-- The organisation, party and identity come from OrganisationOnboardingSubmitted, so they are null until the onboarding is submitted.
-- Each other attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <event>_at is the time of that event.
-- The redo screens and the files to upload are lists and belong in separate unnested models.
with

    organisation_onboarding_started as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingstartedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_onboarding_submitted as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingsubmittedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_onboarding_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_onboarding_rejected as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingrejectevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_onboarding_redo as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingredoevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    liquidity_certificate_partner_selected as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificatepartnerselectedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    bank_certificate_deposit_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_bankcertificateonboardingdepositapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    bank_certificate_idd_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_bankcertificateonboardingiddapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    liquidity_certificate_deposit_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificateonboardingdepositapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    liquidity_certificate_idd_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificateonboardingiddapprovedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_onboarding_dimension as (
        select
            organisation_onboarding_started.organisation_onboarding_id,
            organisation_onboarding_started.user_id,
            organisation_onboarding_started.country_code,
            organisation_onboarding_started.device_id,
            organisation_onboarding_started.device_os,
            organisation_onboarding_started.flow_id,
            organisation_onboarding_started.flow_subtype,
            organisation_onboarding_started.happened_at as started_at,
            organisation_onboarding_submitted.organisation_id,
            organisation_onboarding_submitted.organisationparty_organisationpartyid as organisation_party_id,
            organisation_onboarding_submitted.organisationparty_identityid as identity_id,
            organisation_onboarding_submitted.organisationparty_role as organisation_party_role,
            organisation_onboarding_submitted.happened_at as submitted_at,
            organisation_onboarding_approved.happened_at as approved_at,
            organisation_onboarding_approved.approved_by,
            organisation_onboarding_approved.initiation_type as approval_initiation_type,
            organisation_onboarding_rejected.happened_at as rejected_at,
            organisation_onboarding_rejected.rejected_by,
            organisation_onboarding_rejected.initiation_type as rejection_initiation_type,
            organisation_onboarding_rejected.reason as rejection_reason,
            organisation_onboarding_rejected.message as rejection_message,
            organisation_onboarding_rejected.internal_reason as rejection_internal_reason,
            organisation_onboarding_rejected.internal_message as rejection_internal_message,
            organisation_onboarding_redo.happened_at as redo_at,
            organisation_onboarding_redo.redo_by,
            organisation_onboarding_redo.initiation_type as redo_initiation_type,
            organisation_onboarding_redo.reason as redo_reason,
            organisation_onboarding_redo.message as redo_message,
            liquidity_certificate_partner_selected.liquidity_certificate_partner,
            liquidity_certificate_partner_selected.happened_at as liquidity_certificate_partner_selected_at,
            bank_certificate_deposit_approved.happened_at as bank_certificate_deposit_approved_at,
            bank_certificate_idd_approved.happened_at as bank_certificate_idd_approved_at,
            liquidity_certificate_deposit_approved.happened_at as liquidity_certificate_deposit_approved_at,
            liquidity_certificate_idd_approved.happened_at as liquidity_certificate_idd_approved_at
        from organisation_onboarding_started
        left join organisation_onboarding_submitted
            on organisation_onboarding_started.organisation_onboarding_id = organisation_onboarding_submitted.organisation_onboarding_id
        left join organisation_onboarding_approved
            on organisation_onboarding_started.organisation_onboarding_id = organisation_onboarding_approved.organisation_onboarding_id
        left join organisation_onboarding_rejected
            on organisation_onboarding_started.organisation_onboarding_id = organisation_onboarding_rejected.organisation_onboarding_id
        left join organisation_onboarding_redo
            on organisation_onboarding_started.organisation_onboarding_id = organisation_onboarding_redo.organisation_onboarding_id
        left join liquidity_certificate_partner_selected
            on organisation_onboarding_started.organisation_onboarding_id = liquidity_certificate_partner_selected.organisation_onboarding_id
        left join bank_certificate_deposit_approved
            on organisation_onboarding_started.organisation_onboarding_id = bank_certificate_deposit_approved.organisation_onboarding_id
        left join bank_certificate_idd_approved
            on organisation_onboarding_started.organisation_onboarding_id = bank_certificate_idd_approved.organisation_onboarding_id
        left join liquidity_certificate_deposit_approved
            on organisation_onboarding_started.organisation_onboarding_id = liquidity_certificate_deposit_approved.organisation_onboarding_id
        left join liquidity_certificate_idd_approved
            on organisation_onboarding_started.organisation_onboarding_id = liquidity_certificate_idd_approved.organisation_onboarding_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            organisation_onboarding_id,
            user_id,
            country_code,
            device_id,
            device_os,
            flow_id,
            flow_subtype,
            started_at,
            organisation_id,
            organisation_party_id,
            identity_id,
            organisation_party_role,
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
            liquidity_certificate_partner,
            liquidity_certificate_partner_selected_at,
            bank_certificate_deposit_approved_at,
            bank_certificate_idd_approved_at,
            liquidity_certificate_deposit_approved_at,
            liquidity_certificate_idd_approved_at
        from organisation_onboarding_dimension
    )

select *
from final

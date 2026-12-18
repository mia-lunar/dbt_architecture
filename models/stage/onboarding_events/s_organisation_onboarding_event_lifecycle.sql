{{ config(materialized="table", schema="stage") }}

-- Event lifecycle of an organisation onboarding: one row per event that happened to an organisation onboarding.
-- Grain: one occurrence of one event (event_name + the id of the event model row); stated by id.
-- Purpose: analysts studying how onboardings move through their steps, including non-linear flows.
-- This is the union of all events of the organisation onboarding entity. It is not a current-state model and
-- not a spine: every occurrence is kept (row_number = 1 only removes duplicate deliveries), so an onboarding
-- redone twice has two redo rows. most_recent_sequence is not used.
-- The model has only the columns that most events share. Details of one event are in its event model;
-- the current state of the onboarding is in s_organisation_onboarding.
-- flow_id and initiation_type are null for the events that do not have them.
with

    organisation_onboarding_started as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingstartedevent") }}
        where row_number = 1
    ),

    organisation_onboarding_submitted as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingsubmittedevent") }}
        where row_number = 1
    ),

    organisation_onboarding_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingapprovedevent") }}
        where row_number = 1
    ),

    organisation_onboarding_rejected as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingrejectevent") }}
        where row_number = 1
    ),

    organisation_onboarding_redo as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_organisationonboardingredoevent") }}
        where row_number = 1
    ),

    onboarding_files_to_upload as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_onboardingfilestouploadevent") }}
        where row_number = 1
    ),

    liquidity_certificate_partner_selected as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificatepartnerselectedevent") }}
        where row_number = 1
    ),

    bank_certificate_deposit_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_bankcertificateonboardingdepositapprovedevent") }}
        where row_number = 1
    ),

    bank_certificate_idd_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_bankcertificateonboardingiddapprovedevent") }}
        where row_number = 1
    ),

    liquidity_certificate_deposit_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificateonboardingdepositapprovedevent") }}
        where row_number = 1
    ),

    liquidity_certificate_idd_approved as (
        select *
        from {{ ref("e_onboarding_events_organisation_onboarding_liquiditycertificateonboardingiddapprovedevent") }}
        where row_number = 1
    ),

    organisation_onboarding_events as (
        select
            'started' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            cast(null as varchar) as initiation_type
        from organisation_onboarding_started

        union all

        select
            'submitted' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            cast(null as varchar) as initiation_type
        from organisation_onboarding_submitted

        union all

        select
            'approved' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from organisation_onboarding_approved

        union all

        select
            'rejected' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from organisation_onboarding_rejected

        union all

        select
            'redo' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from organisation_onboarding_redo

        union all

        select
            'files_to_upload' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            cast(null as varchar) as initiation_type
        from onboarding_files_to_upload

        union all

        select
            'liquidity_certificate_partner_selected' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            cast(null as varchar) as flow_id,
            cast(null as varchar) as initiation_type
        from liquidity_certificate_partner_selected

        union all

        select
            'bank_certificate_deposit_approved' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from bank_certificate_deposit_approved

        union all

        select
            'bank_certificate_idd_approved' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from bank_certificate_idd_approved

        union all

        select
            'liquidity_certificate_deposit_approved' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from liquidity_certificate_deposit_approved

        union all

        select
            'liquidity_certificate_idd_approved' as event_name,
            id as event_id,
            organisation_onboarding_id,
            happened_at,
            flow_id,
            initiation_type
        from liquidity_certificate_idd_approved
    ),

    organisation_onboarding_lifecycle as (
        select
            {{ generate_surrogate_key(["event_name", "event_id"]) }} as id,  -- grain: one occurrence of one event
            organisation_onboarding_id,
            event_name,
            happened_at,
            flow_id,
            initiation_type
        from organisation_onboarding_events
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_onboarding_id,
            event_name,
            happened_at,
            flow_id,
            initiation_type
        from organisation_onboarding_lifecycle
    )

select *
from final

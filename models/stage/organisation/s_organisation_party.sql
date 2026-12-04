{{ config(materialized="table", schema="stage") }}

-- Current state of an organisation party: one row per organisation party.
-- Grain: organisation_party_id
-- The parties are taken from OrganisationPartyCreated. This assumes it holds every organisation_party_id.
-- Each attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- except created_at, signed_up_at, activated_at and closed_at, which are the time of that event.
with
    organisation_party_created as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartycreated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_party_signed_up as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartysignedup") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_party_activated as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartyactivated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_party_closed as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartyclosed") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_party_migrated as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartymigrated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_party_dimension as (
        select
            organisation_party_created.organisation_party_id,
            organisation_party_created.identity_id,
            organisation_party_created.country_code,
            organisation_party_created.happened_at as created_at,
            organisation_party_signed_up.happened_at as signed_up_at,
            organisation_party_activated.happened_at as activated_at,
            organisation_party_closed.happened_at as closed_at,
            organisation_party_migrated.legacy_user_id
        from organisation_party_created
        left join organisation_party_signed_up
            on organisation_party_created.organisation_party_id = organisation_party_signed_up.organisation_party_id
        left join organisation_party_activated
            on organisation_party_created.organisation_party_id = organisation_party_activated.organisation_party_id
        left join organisation_party_closed
            on organisation_party_created.organisation_party_id = organisation_party_closed.organisation_party_id
        left join organisation_party_migrated
            on organisation_party_created.organisation_party_id = organisation_party_migrated.organisation_party_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            organisation_party_id,
            identity_id,
            country_code,
            created_at,
            signed_up_at,
            activated_at,
            closed_at,
            legacy_user_id
        from organisation_party_dimension
    )

select *
from final

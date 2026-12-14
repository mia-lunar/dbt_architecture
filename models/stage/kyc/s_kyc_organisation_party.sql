{{ config(materialized="table", schema="stage") }}

-- KYC state of an organisation party: one row per organisation party.
-- Grain: organisation_party_id
-- The organisation parties are taken from OrganisationPartyCreated. This assumes that event holds every
-- organisation_party_id; the relationship tests from the KYC organisation party events to it check this.
-- Only single-value KYC attributes are included. KYC files, other income sources and skipped file categories are lists
-- and belong in separate unnested models, which are not built yet.
-- Each attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <attribute>_updated_at is the time of that event.
with

    organisation_party_created as (
        select *
        from {{ ref("e_organisation_organisation_party_organisationpartycreated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_party_other_income_updated as (
        select *
        from {{ ref("e_kyc_organisationparty_otherincomeupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_party_dimension as (
        select
            organisation_party_created.organisation_party_id,
            kyc_organisation_party_other_income_updated.other_income_description,
            kyc_organisation_party_other_income_updated.happened_at as other_income_updated_at
        from organisation_party_created
        left join kyc_organisation_party_other_income_updated
            on organisation_party_created.organisation_party_id = kyc_organisation_party_other_income_updated.organisation_party_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            organisation_party_id,
            other_income_description,
            other_income_updated_at
        from kyc_organisation_party_dimension
    )

select *
from final

{{ config(materialized="table", schema="stage") }}

-- KYC state of an identity: one row per identity.
-- Grain: identity_id
-- The identities are taken from s_identity_registry, the entity list of the identity service. No event is unioned in.
-- Identities missing from the registry are not in this model, and identities with no KYC event are present with nulls.
-- Only single-value KYC attributes are included. Citizenships, KYC files and tax residencies are lists and
-- belong in separate unnested models, which are not built yet.
-- Each attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <attribute>_updated_at is the time of that event.
with

    identity_registry as (
        select *
        from {{ ref("s_identity_registry") }}
    ),

    kyc_identity_birth_country_updated as (
        select *
        from {{ ref("e_kyc_identity_birthcountryupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_identity_dimension as (
        select
            identity_registry.identity_id,
            kyc_identity_birth_country_updated.country_code as birth_country_code,
            kyc_identity_birth_country_updated.happened_at as birth_country_updated_at
        from identity_registry
        left join kyc_identity_birth_country_updated
            on identity_registry.identity_id = kyc_identity_birth_country_updated.identity_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            identity_id,
            birth_country_code,
            birth_country_updated_at
        from kyc_identity_dimension
    )

select *
from final

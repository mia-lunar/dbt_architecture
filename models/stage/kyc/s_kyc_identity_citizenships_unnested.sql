{{ config(materialized="table", schema="stage") }}

-- Identity citizenships: one row per element of the list.
-- Grain: id (identity_id + country_code)
-- The citizenships list of the latest KycIdentityCitizenshipsUpdated event of each identity (row_number = 1 and most_recent_sequence) is unnested into rows.
-- struct keys use the casing of the lake schema, the same as the other KYC event models
with

    source_updated as (
        select *
        from {{ ref("e_kyc_identity_citizenshipsupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an identity whose latest event has an empty list gets no rows
    elements as (
        select
            source_event.identity_id,
            cast(item.CountryCode as varchar) as country_code,
            source_event.happened_at as citizenships_updated_at
        from source_updated as source_event
        inner join source_event.citizenships as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["identity_id", "country_code"]) }} as id,  -- grain: one element of one identity
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            identity_id,
            country_code,
            citizenships_updated_at
        from elements_keyed
    )

select *
from final

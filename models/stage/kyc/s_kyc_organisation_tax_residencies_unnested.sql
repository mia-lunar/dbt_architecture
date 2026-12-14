{{ config(materialized="table", schema="stage") }}

-- Organisation tax residencies: one row per element of the list.
-- Grain: id (organisation_id + country_code + tin)
-- The tax_residencies list of the latest KycOrganisationTaxResidenciesUpdated event of each organisation (row_number = 1 and most_recent_sequence) is unnested into rows.
-- struct keys use the casing of the lake schema, the same as the other KYC event models
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisation_taxresidenciesupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an organisation whose latest event has an empty list gets no rows
    elements as (
        select
            source_event.organisation_id,
            cast(item.CountryCode as varchar) as country_code,
            cast(item.TIN as varchar) as tin,
            source_event.happened_at as tax_residencies_updated_at
        from source_updated as source_event
        inner join source_event.tax_residencies as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_id", "country_code", "tin"]) }} as id,  -- grain: one element of one organisation
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_id,
            country_code,
            tin,
            tax_residencies_updated_at
        from elements_keyed
    )

select *
from final

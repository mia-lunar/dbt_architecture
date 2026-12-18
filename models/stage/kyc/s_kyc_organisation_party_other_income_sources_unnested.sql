{{ config(materialized="table", schema="stage") }}

-- Organisation party other income sources: one row per element of the list.
-- Grain: id (organisation_party_id + other_income_source). A source repeated in the list appears once.
-- The other_income_sources list of the latest KycOrganisationPartyOtherIncomeUpdated event of each organisation party (row_number = 1 and most_recent_sequence) is unnested into rows.
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisationparty_otherincomeupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an organisation party whose latest event has an empty list gets no rows
    -- distinct: a source listed twice for the same party is one row, since the id is the party and the source
    elements as (
        select distinct
            source_event.organisation_party_id,
            cast(item as varchar) as other_income_source,
            source_event.happened_at as other_income_sources_updated_at
        from source_updated as source_event
        inner join source_event.other_income_sources as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_party_id", "other_income_source"]) }} as id,  -- grain: one element of one organisation party
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_party_id,
            other_income_source,
            other_income_sources_updated_at
        from elements_keyed
    )

select *
from final

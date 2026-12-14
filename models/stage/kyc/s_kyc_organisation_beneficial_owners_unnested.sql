{{ config(materialized="table", schema="stage") }}

-- Organisation beneficial owners: one row per element of the list.
-- Grain: id (organisation_id + first_name + last_name + birth_date + country_of_residence + birth_country)
-- The beneficial_owners list of the latest KycOrganisationBeneficialOwnersUpdated event of each organisation (row_number = 1 and most_recent_sequence) is unnested into rows.
-- struct keys use the casing of the lake schema, the same as the other KYC event models
-- Citizenships and TaxLiableInCountries are lists inside each owner. They are not unnested here.
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisation_beneficialownersupdated") }}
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
            cast(item.FirstName as varchar) as first_name,
            cast(item.LastName as varchar) as last_name,
            cast(item.BirthDate as varchar) as birth_date,
            cast(item.CountryOfResidence as varchar) as country_of_residence,
            cast(item.BirthCountry as varchar) as birth_country,
            source_event.happened_at as beneficial_owners_updated_at
        from source_updated as source_event
        inner join source_event.beneficial_owners as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_id", "first_name", "last_name", "birth_date", "country_of_residence", "birth_country"]) }} as id,  -- grain: one element of one organisation
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_id,
            first_name,
            last_name,
            birth_date,
            country_of_residence,
            birth_country,
            beneficial_owners_updated_at
        from elements_keyed
    )

select *
from final

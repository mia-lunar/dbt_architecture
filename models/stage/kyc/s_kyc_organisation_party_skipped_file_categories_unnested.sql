{{ config(materialized="table", schema="stage") }}

-- Organisation party skipped file categories: one row per element of the list.
-- Grain: id (organisation_party_id + file_category + message)
-- The skipped_file_categories list of the latest KycOrganisationPartySkippedFileCategoriesUpdated event of each organisation party (row_number = 1 and most_recent_sequence) is unnested into rows.
-- struct keys use the casing of the lake schema, the same as the other KYC event models
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisationparty_skippedfilecategoriesupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an organisation party whose latest event has an empty list gets no rows
    elements as (
        select
            source_event.organisation_party_id,
            cast(item.FileCategory as varchar) as file_category,
            cast(item.Message as varchar) as message,
            source_event.happened_at as skipped_file_categories_updated_at
        from source_updated as source_event
        inner join source_event.skipped_file_categories as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_party_id", "file_category", "message"]) }} as id,  -- grain: one element of one organisation party
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_party_id,
            file_category,
            message,
            skipped_file_categories_updated_at
        from elements_keyed
    )

select *
from final

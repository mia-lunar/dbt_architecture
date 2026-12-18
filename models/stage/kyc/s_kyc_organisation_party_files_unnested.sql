{{ config(materialized="table", schema="stage") }}

-- Organisation party files: one row per element of the list.
-- Grain: id (organisation_party_id + file_id + category + internal_file_name + upload_source + content_type)
-- The files list of the latest KycOrganisationPartyKycFilesUpdated event of each organisation party (row_number = 1 and most_recent_sequence) is unnested into rows.
-- struct keys use the casing of the lake schema, the same as the other KYC event models
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisationparty_kycfilesupdated") }}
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
            cast(item.ID as varchar) as file_id,
            cast(item.Category as varchar) as category,
            cast(item.InternalFileName as varchar) as internal_file_name,
            cast(item.UploadSource as varchar) as upload_source,
            cast(item.ContentType as varchar) as content_type,
            source_event.happened_at as files_updated_at
        from source_updated as source_event
        inner join source_event.files as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_party_id", "file_id", "category", "internal_file_name", "upload_source", "content_type"]) }} as id,  -- grain: one element of one organisation party
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_party_id,
            file_id,
            category,
            internal_file_name,
            upload_source,
            content_type,
            files_updated_at
        from elements_keyed
    )

select *
from final

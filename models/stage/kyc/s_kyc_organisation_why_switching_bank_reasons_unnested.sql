{{ config(materialized="table", schema="stage") }}

-- Organisation why switching bank reasons: one row per element of the list.
-- Grain: id (organisation_id + reason)
-- The why_switching_bank_reasons list of the latest KycOrganisationWhySwitchingBankReasonsUpdated event of each organisation (row_number = 1 and most_recent_sequence) is unnested into rows.
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisation_whyswitchingbankreasonsupdated") }}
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
            cast(item as varchar) as reason,
            source_event.happened_at as why_switching_bank_reasons_updated_at
        from source_updated as source_event
        inner join source_event.why_switching_bank_reasons as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_id", "reason"]) }} as id,  -- grain: one element of one organisation
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_id,
            reason,
            why_switching_bank_reasons_updated_at
        from elements_keyed
    )

select *
from final

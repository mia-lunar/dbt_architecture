{{ config(materialized="table", schema="stage") }}

-- Organisation payment options: one row per element of the list.
-- Grain: id (organisation_id + payment_option)
-- The payment_options list of the latest KycOrganisationPaymentOptionsUpdated event of each organisation (row_number = 1 and most_recent_sequence) is unnested into rows.
with

    source_updated as (
        select *
        from {{ ref("e_kyc_organisation_paymentoptionsupdated") }}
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
            cast(item as varchar) as payment_option,
            source_event.happened_at as payment_options_updated_at
        from source_updated as source_event
        inner join source_event.payment_options as item on true  -- array
    ),

    elements_keyed as (
        select
            {{ generate_surrogate_key(["organisation_id", "payment_option"]) }} as id,  -- grain: one element of one organisation
            *
        from elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            organisation_id,
            payment_option,
            payment_options_updated_at
        from elements_keyed
    )

select *
from final

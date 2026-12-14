{{ config(materialized="table", schema="stage") }}

-- Matches registered on a screening: one row per screening and match.
-- Grain: id (screening_id + match_id)
-- The matches array of the latest MatchesRegisteredV2 event of each screening is unnested into rows.
with
    screening_matches_registered as (
        select *
        from {{ ref("e_counterparty_screening_screening_matchesregisteredv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: a screening with an empty matches list gets no rows
    screening_match_elements as (
        select distinct -- necessary with the distinct because the array contains true duplicates
            matches_event.screening_id,
            cast(match_element.id as varchar) as match_id,
            cast(match_element.list_profile_key as varchar) as list_profile_key,
            cast(match_element.list_profile_id as varchar) as list_profile_id,
            cast(match_element.list_id as varchar) as list_id,
            cast(match_element.client_id as varchar) as client_id,
            matches_event.happened_at as matches_registered_at
        from screening_matches_registered as matches_event
        inner join matches_event.matches as match_element on true  -- array
    ),

    screening_match_elements_keyed as (
        select
            {{ generate_surrogate_key(["screening_id", "match_id"]) }} as id,  -- grain: one match of one screening
            *
        from screening_match_elements
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            screening_id,
            match_id,
            list_profile_key,
            list_profile_id,
            list_id,
            client_id,
            matches_registered_at
        from screening_match_elements_keyed
    )

select *
from final

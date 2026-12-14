{{ config(materialized="table", schema="stage") }}

-- Update reasons of a risk profile: one row per risk profile and update reason.
-- Grain: id (riskprofile_id + update_reason)
-- The update_reasons array of the latest RiskScoreUpdated (riskprofilev2) event of each profile is unnested into rows.
with
    risk_score_updated as (
        select *
        from {{ ref("e_riskprofile_riskprofilev2_riskscoreupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: a profile whose latest event has an empty update_reasons list gets no rows
    -- the elements are plain strings
    riskprofile_update_reasons as (
        select distinct -- distinct so a reason repeated in the list gives one row and the grain holds
            score_event.riskprofile_id,
            cast(update_reason_element as varchar) as update_reason,
            score_event.happened_at as risk_score_updated_at
        from risk_score_updated as score_event
        inner join score_event.update_reasons as update_reason_element on true  -- array
    ),

    riskprofile_update_reasons_keyed as (
        select
            {{ generate_surrogate_key(["riskprofile_id", "update_reason"]) }} as id,  -- grain: one update reason of one risk profile
            *
        from riskprofile_update_reasons
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            riskprofile_id,
            update_reason,
            risk_score_updated_at
        from riskprofile_update_reasons_keyed
    )

select *
from final

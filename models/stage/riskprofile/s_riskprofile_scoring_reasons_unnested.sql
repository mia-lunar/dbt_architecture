{{ config(materialized="table", schema="stage") }}

-- Scoring reasons of a risk profile: one row per risk profile and scoring reason.
-- Grain: id (riskprofile_id + scoring_reason)
-- The scoring_reasons array of the latest RiskScoreUpdated (riskprofilev2) event of each profile is unnested into rows.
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
    -- inner join: a profile whose latest event has an empty scoring_reasons list gets no rows
    -- the elements are plain strings
    riskprofile_scoring_reasons as (
        select distinct -- distinct so a reason repeated in the list gives one row and the grain holds
            score_event.riskprofile_id,
            cast(scoring_reason_element as varchar) as scoring_reason,
            score_event.happened_at as risk_score_updated_at
        from risk_score_updated as score_event
        inner join score_event.scoring_reasons as scoring_reason_element on true  -- array
    ),

    riskprofile_scoring_reasons_keyed as (
        select
            {{ generate_surrogate_key(["riskprofile_id", "scoring_reason"]) }} as id,  -- grain: one scoring reason of one risk profile
            *
        from riskprofile_scoring_reasons
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            riskprofile_id,
            scoring_reason,
            risk_score_updated_at
        from riskprofile_scoring_reasons_keyed
    )

select *
from final

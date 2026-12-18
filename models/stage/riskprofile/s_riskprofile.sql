{{ config(materialized="table", schema="stage") }}

-- Current state of a risk profile: one row per risk profile.
-- Grain: riskprofile_id
-- The risk profiles are taken from RiskScoreUpdated (riskprofilev2). There is no created event, and this
-- assumes RiskScoreUpdated holds every riskprofile_id; the relationship tests from ProfileAddedToRiskSegment
-- and ProfileRemovedFromRiskSegment (riskprofilev2) to RiskScoreUpdated check this.
-- classification, risk_score and risk_score_updated_at are the latest values from RiskScoreUpdated.
-- risk_segment_added_* and risk_segment_removed_* are the latest ProfileAddedToRiskSegment and
-- ProfileRemovedFromRiskSegment events of the profile: the last segment added and the last segment removed,
-- not the full list of segments the profile is in now.
-- Only the riskprofilev2 entity type is used; the legacy riskprofile entity type holds historic events only.
-- The scoring and update reasons are arrays and are in s_riskprofile_scoring_reasons_unnested and
-- s_riskprofile_update_reasons_unnested.
-- Each event is read with row_number = 1 and most_recent_sequence.
with

    risk_score_updated as (
        select *
        from {{ ref("e_riskprofile_riskprofilev2_riskscoreupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    profile_added_to_risk_segment as (
        select *
        from {{ ref("e_riskprofile_riskprofilev2_profileaddedtorisksegment") }}
        where row_number = 1 and most_recent_sequence
    ),

    profile_removed_from_risk_segment as (
        select *
        from {{ ref("e_riskprofile_riskprofilev2_profileremovedfromrisksegment") }}
        where row_number = 1 and most_recent_sequence
    ),

    riskprofile_dimension as (
        select
            risk_score_updated.riskprofile_id,
            risk_score_updated.classification,
            risk_score_updated.risk_score,
            risk_score_updated.happened_at as risk_score_updated_at,
            profile_added_to_risk_segment.risk_segment as risk_segment_added,
            profile_added_to_risk_segment.actor as risk_segment_added_actor,
            profile_added_to_risk_segment.reason as risk_segment_added_reason,
            profile_added_to_risk_segment.happened_at as risk_segment_added_at,
            profile_removed_from_risk_segment.risk_segment as risk_segment_removed,
            profile_removed_from_risk_segment.actor as risk_segment_removed_actor,
            profile_removed_from_risk_segment.reason as risk_segment_removed_reason,
            profile_removed_from_risk_segment.happened_at as risk_segment_removed_at
        from risk_score_updated
        left join profile_added_to_risk_segment
            on risk_score_updated.riskprofile_id = profile_added_to_risk_segment.riskprofile_id
        left join profile_removed_from_risk_segment
            on risk_score_updated.riskprofile_id = profile_removed_from_risk_segment.riskprofile_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            riskprofile_id,
            classification,
            risk_score,
            risk_score_updated_at,
            risk_segment_added,
            risk_segment_added_actor,
            risk_segment_added_reason,
            risk_segment_added_at,
            risk_segment_removed,
            risk_segment_removed_actor,
            risk_segment_removed_reason,
            risk_segment_removed_at
        from riskprofile_dimension
    )

select *
from final

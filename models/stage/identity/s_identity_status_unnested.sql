{{ config(materialized="table", schema="stage") }}

-- Current statuses of an identity: one row per identity and status.
-- Grain: id (identity_id + status)
-- The statuses array of the latest IdentityStatusUpdated event is unnested into rows.
with
    identity_status_updated as (
        select *
        from {{ ref("e_identity_identity_identitystatusupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an identity with an empty statuses list gets no rows
    identity_statuses as (
        select
            status_event.identity_id,
            cast(status as varchar) as status,
            status_event.happened_at as status_updated_at
        from identity_status_updated as status_event
        inner join status_event.statuses as status on true  -- array
    ),

    identity_statuses_keyed as (
        select
            {{ generate_surrogate_key(["identity_id", "status"]) }} as id,  -- grain: one status of one identity
            *
        from identity_statuses
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            identity_id,
            status,
            status_updated_at
        from identity_statuses_keyed
    )

select *
from final

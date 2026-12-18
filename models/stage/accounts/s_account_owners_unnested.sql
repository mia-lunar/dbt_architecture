{{ config(materialized="table", schema="stage") }}

-- Current owners of an account: one row per account and owner.
-- Grain: id (account_id + owner_id)
-- The owners array of the latest UpdatedEventV4 event is unnested into rows.
with
    account_updated as (
        select *
        from {{ ref("e_accounts_account_updatedeventv4") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an account with an empty owners list gets no rows
    -- the keys inside each owner are snake_case in the lake (owner_id, owner_type)
    account_owners as (
        select
            owner_event.account_id,
            cast(owner.owner_id as varchar) as owner_id,
            cast(owner.owner_type as varchar) as owner_type,
            owner_event.happened_at as owners_updated_at
        from account_updated as owner_event
        inner join owner_event.owners as owner on true  -- array
    ),

    account_owners_keyed as (
        select
            {{ generate_surrogate_key(["account_id", "owner_id"]) }} as id,  -- grain: one owner of one account
            *
        from account_owners
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            account_id,
            owner_id,
            owner_type,
            owners_updated_at
        from account_owners_keyed
    )

select *
from final

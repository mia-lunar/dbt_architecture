{{ config(materialized="table", schema="stage") }}

-- Current state of an account: one row per account.
-- Grain: account_id
-- The accounts are taken from CreatedEvent. This assumes CreatedEvent holds every account_id;
-- the relationship test from UpdatedEventV4 to CreatedEvent checks this.
-- origin_country_code and created_at come from CreatedEvent.
-- currency, state, ledger_system and ledger_system_account_type are the latest values from
-- UpdatedEventV4 (row_number = 1 and most_recent_sequence); updated_at is the time of that event.
-- owners is a list and belongs in s_account_owners_unnested.
with

    account_created as (
        select *
        from {{ ref("e_accounts_account_createdevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_updated as (
        select *
        from {{ ref("e_accounts_account_updatedeventv4") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_dimension as (
        select
            account_created.account_id,
            account_created.origin_country_code,
            account_created.happened_at as created_at,
            account_updated.currency,
            account_updated.state,
            account_updated.ledger_system,
            account_updated.ledger_system_account_type,
            account_updated.happened_at as updated_at
        from account_created
        left join account_updated
            on account_created.account_id = account_updated.account_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            account_id,
            origin_country_code,
            created_at,
            currency,
            state,
            ledger_system,
            ledger_system_account_type,
            updated_at
        from account_dimension
    )

select *
from final

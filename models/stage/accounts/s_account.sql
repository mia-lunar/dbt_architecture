{{ config(materialized="table", schema="stage") }}

-- Current state of an account: one row per account.
-- Grain: account_id
-- The accounts are taken from s_account_registry (CreatedEvent and AdditionalAccountCreatedV2).
-- origin_country_code and created_at come from CreatedEvent, left-joined, so an account without a
-- CreatedEvent (an additional account only) gets null for them.
-- currency, state, ledger_system and ledger_system_account_type are the latest values from
-- UpdatedEventV4 (row_number = 1 and most_recent_sequence); updated_at is the time of that event.
-- primary_user_id and primary_account_updated_at come from the latest PrimaryAccountUpdatedForUser
-- event of the account (accounts_view).
-- additional_account_user_id, payment_type, account_type and additional_account_created_at come from
-- AdditionalAccountCreatedV2 (accounts_view). Accounts that are not additional accounts get null.
-- owners is a list and belongs in s_account_owners_unnested.
with

    account_registry as (
        select *
        from {{ ref("s_account_registry") }}
    ),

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

    account_primary_updated_for_user as (
        select *
        from {{ ref("e_accounts_view_account_primaryaccountupdatedforuser") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_additional_created as (
        select *
        from {{ ref("e_accounts_view_accounts_view_additionalaccountcreatedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_dimension as (
        select
            account_registry.account_id,
            account_created.origin_country_code,
            coalesce(account_created.happened_at, account_additional_created.happened_at) as created_at,
            account_updated.currency,
            account_updated.state,
            account_updated.ledger_system,
            account_updated.ledger_system_account_type,
            account_updated.happened_at as updated_at,
            account_primary_updated_for_user.user_id as primary_user_id,
            account_primary_updated_for_user.happened_at as primary_account_updated_at,
            account_additional_created.user_id as additional_account_user_id,
            account_additional_created.payment_type,
            account_additional_created.account_type,
            account_additional_created.happened_at as additional_account_created_at
        from account_registry
        left join account_created
            on account_registry.account_id = account_created.account_id
        left join account_updated
            on account_registry.account_id = account_updated.account_id
        left join account_primary_updated_for_user
            on account_registry.account_id = account_primary_updated_for_user.account_id
        left join account_additional_created
            on account_registry.account_id = account_additional_created.account_id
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
            updated_at,
            primary_user_id,
            primary_account_updated_at,
            additional_account_user_id,
            payment_type,
            account_type,
            additional_account_created_at
        from account_dimension
    )

select *
from final

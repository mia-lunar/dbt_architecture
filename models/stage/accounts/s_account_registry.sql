{{ config(materialized="table", schema="stage") }}

-- Registry of every account known to the accounts service, from the account ids in AccountCreatedEvent,
-- AdditionalAccountCreatedV2 and PrimaryAccountUpdatedForUser (accounts_view).
-- Grain: account_id. The union (not union all) removes the overlap between the events.
with
    account_created as (
        select *
        from {{ ref("e_accounts_account_createdevent") }}
        where row_number = 1
    ),

    account_additional_created as (
        select *
        from {{ ref("e_accounts_view_accounts_view_additionalaccountcreatedv2") }}
        where row_number = 1
    ),

    account_primary_updated_for_user as (
        select *
        from {{ ref("e_accounts_view_account_primaryaccountupdatedforuser") }}
        where row_number = 1
    ),

    -- union (not union all) removes the overlap between the events
    all_accounts as (
        select account_id from account_created
        union
        select account_id from account_additional_created
        union
        select account_id from account_primary_updated_for_user
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            account_id
        from all_accounts
    )

select *
from final

{{ config(materialized="table", schema="stage") }}

-- Current state of an accountv2 account in account-management-service: one row per account.
-- Grain: account_id
-- The accounts are taken from AccountCreated (accountv2). This assumes AccountCreated holds every account_id;
-- the relationship tests from AccountOwnershipUpdated, AccessAdded and AccessRemoved to AccountCreated check this.
-- owner, account identifications, account system, currency, country, category and created_at come from AccountCreated.
-- new/former owner and ownership_updated_at are the latest values from AccountOwnershipUpdated.
-- access_added_* and access_removed_* are the latest AccessAdded and AccessRemoved events of the account:
-- the last user relation that gained or lost access, not the full list of who has access now.
-- Each event is read with row_number = 1 and most_recent_sequence.
with

    account_created as (
        select *
        from {{ ref("e_account_management_accountv2_accountcreated") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_ownership_updated as (
        select *
        from {{ ref("e_account_management_accountv2_accountownershipupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_closed as (
        select *
        from {{ ref("e_account_management_accountv2_accountclosed") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_access_added as (
        select *
        from {{ ref("e_account_management_accountv2_accessadded") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_access_removed as (
        select *
        from {{ ref("e_account_management_accountv2_accessremoved") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_management_dimension as (
        select
            account_created.account_id,
            account_created.owner_id,
            account_created.owner_type,
            account_created.account_identifications_bic,
            account_created.account_identifications_bban,
            account_created.account_identifications_iban,
            account_created.account_identifications_domestic_account_number,
            account_created.account_system,
            account_created.currency_code,
            account_created.country_code,
            account_created.account_category,
            account_created.happened_at as created_at,
            account_closed.happened_at as closed_at,
            account_ownership_updated.new_account_owner_id,
            account_ownership_updated.new_account_owner_type,
            account_ownership_updated.former_account_owner_id,
            account_ownership_updated.former_account_owner_type,
            account_ownership_updated.happened_at as ownership_updated_at,
            account_access_added.user_relation_id as access_added_user_relation_id,
            account_access_added.happened_at as access_added_at,
            account_access_removed.user_relation_id as access_removed_user_relation_id,
            account_access_removed.happened_at as access_removed_at
        from account_created
        left join account_closed
            on account_created.account_id = account_closed.account_id
        left join account_ownership_updated
            on account_created.account_id = account_ownership_updated.account_id
        left join account_access_added
            on account_created.account_id = account_access_added.account_id
        left join account_access_removed
            on account_created.account_id = account_access_removed.account_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            account_id,
            owner_id,
            owner_type,
            account_identifications_bic,
            account_identifications_bban,
            account_identifications_iban,
            account_identifications_domestic_account_number,
            account_system,
            currency_code,
            country_code,
            account_category,
            created_at,
            closed_at,
            new_account_owner_id,
            new_account_owner_type,
            former_account_owner_id,
            former_account_owner_type,
            ownership_updated_at,
            access_added_user_relation_id,
            access_added_at,
            access_removed_user_relation_id,
            access_removed_at
        from account_management_dimension
    )

select *
from final

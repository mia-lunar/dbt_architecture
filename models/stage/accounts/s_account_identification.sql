{{ config(materialized="table", schema="stage") }}

-- Current state of an account identification: one row per account identification.
-- Grain: account_identification_id
-- The account identifications are taken from Identification AssignedEvent, the only event of the entity.
-- Each attribute is the latest value from that event (row_number = 1 and most_recent_sequence);
-- assigned_at is the time of that event.
-- An account can have more than one identification, so this is not folded into s_account.
with

    account_identification_assigned as (
        select *
        from {{ ref("e_accounts_account_identification_assignedevent") }}
        where row_number = 1 and most_recent_sequence
    ),

    account_identification_dimension as (
        select
            account_identification_id,
            account_id,
            account_identification_domestic_account_number,
            account_identification_bban,
            account_identification_iban,
            account_identification_clearing_country,
            happened_at as assigned_at
        from account_identification_assigned
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            account_identification_id,
            account_id,
            account_identification_domestic_account_number,
            account_identification_bban,
            account_identification_iban,
            account_identification_clearing_country,
            assigned_at
        from account_identification_dimension
    )

select *
from final

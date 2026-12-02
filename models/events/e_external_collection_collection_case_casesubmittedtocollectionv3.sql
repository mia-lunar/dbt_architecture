{{
    config(
        materialized="incremental",
        unique_key="id",
        post_hook="{{ unflagSupersededSequences() }}",
        schema="events",
        tags=["integration_event"],
    )
}}

select
    {{ generate_surrogate_key(["_entityid", "_sequence"]) }} as id,  -- grain: one change to one entity
    _entityid,  -- required by unflagSupersededSequences()
    _entityid as collection_case_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('external_case_id') }} as external_case_id,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('impairment_account_id') }} as impairment_account_id,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('account_owner_type') }} as account_owner_type,
    {{ clean_string('account_type') }} as account_type,
    {{ clean_string('debt.principal_amount.amount') }} as debt_principal_amount_amount,
    {{ clean_string('debt.principal_amount.currency_code') }} as debt_principal_amount_currency_code,
    {{ clean_string('debt.interest_amount.amount') }} as debt_interest_amount_amount,
    {{ clean_string('debt.interest_amount.currency_code') }} as debt_interest_amount_currency_code,
    {{ clean_string('debt.fees_amount.amount') }} as debt_fees_amount_amount,
    {{ clean_string('debt.fees_amount.currency_code') }} as debt_fees_amount_currency_code,
    {{ clean_string('debt.subscription_fees_amount.amount') }} as debt_subscription_fees_amount_amount,
    {{ clean_string('debt.subscription_fees_amount.currency_code') }} as debt_subscription_fees_amount_currency_code,
    {{ clean_string('debt.bs_rejection_fees_amount.amount') }} as debt_bs_rejection_fees_amount_amount,
    {{ clean_string('debt.bs_rejection_fees_amount.currency_code') }} as debt_bs_rejection_fees_amount_currency_code,
    {{ clean_string('debt.reminder_fees_amount.amount') }} as debt_reminder_fees_amount_amount,
    {{ clean_string('debt.reminder_fees_amount.currency_code') }} as debt_reminder_fees_amount_currency_code,
    {{ clean_string('debt.total_debt_amount.amount') }} as debt_total_debt_amount_amount,
    {{ clean_string('debt.total_debt_amount.currency_code') }} as debt_total_debt_amount_currency_code,
    is_backlog_impairment as is_backlog_impairment,
    _sequence,
    _timestamp,
    _sequence = max(_sequence) over (partition by _entityid) as most_recent_sequence,
    row_number() over (partition by id order by _timestamp desc) as row_number,
    {{ timestampToTimezone("_timestamp") }} as happened_at,
    {{ datalake_load_column_iceberg() }} as event_day
from
    {{
        source(
            "integrationevents_iceberg",
            "external_collection_collection_case_casesubmittedtocollectionv3",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

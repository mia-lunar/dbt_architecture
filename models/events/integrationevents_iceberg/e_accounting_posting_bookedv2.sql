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
    _entityid as posting_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('client_transaction_id') }} as client_transaction_id,
    {{ clean_string('client_batch_id') }} as client_batch_id,
    {{ clean_string('bookkeeping_type') }} as bookkeeping_type,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('account_address') }} as account_address,
    {{ clean_string('posting_phase') }} as posting_phase,
    {{ clean_string('currency_code') }} as currency_code,
    {{ clean_string('currency_amount') }} as currency_amount,
    {{ clean_string('amount') }} as amount,
    credit as credit,
    {{ clean_string('ledger') }} as ledger,
    erp_account_id as erp_account_id,
    {{ clean_string('erp_account_name') }} as erp_account_name,
    {{ clean_string('erp_product_name') }} as erp_product_name,
    erp_sequence_number as erp_sequence_number,
    {{ clean_string('erp_batch_id') }} as erp_batch_id,
    {{ clean_string('erp_batch_type') }} as erp_batch_type,
    {{ clean_string('erp_value_date') }} as erp_value_date,
    {{ clean_string('erp_account_system_insertion_date') }} as erp_account_system_insertion_date,
    erp_period as erp_period,
    {{ clean_string('created_at') }} as created_at,
    {{ clean_string('commit_status') }} as commit_status,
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
            "accounting_posting_bookedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

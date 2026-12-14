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
    _entityid as posted_transaction_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('journal_id') }} as journal_id,
    {{ clean_string('posting_id') }} as posting_id,
    {{ clean_string('source_id') }} as source_id,
    {{ clean_string('source_entity_type') }} as source_entity_type,
    {{ clean_string('origin_domain') }} as origin_domain,
    {{ clean_string('ledger_erp_mapping_id') }} as ledger_erp_mapping_id,
    {{ clean_string('posting_amount') }} as posting_amount,
    {{ clean_string('posting_amount_lcy') }} as posting_amount_lcy,
    {{ clean_string('posting_currency') }} as posting_currency,
    {{ clean_string('direction') }} as direction,
    {{ clean_string('book_date') }} as book_date,
    {{ clean_string('posting_time') }} as posting_time,
    {{ clean_string('erp_account_number') }} as erp_account_number,
    {{ clean_string('reason') }} as reason,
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
            "ledger_bookkeeping_posted_transaction_notbookedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

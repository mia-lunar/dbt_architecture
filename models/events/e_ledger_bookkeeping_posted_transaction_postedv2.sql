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
    {{ clean_string('erp_external_document_number') }} as erp_external_document_number,
    {{ clean_string('journal_id') }} as journal_id,
    {{ clean_string('posting_id') }} as posting_id,
    {{ clean_string('source_id') }} as source_id,
    {{ clean_string('source_entity_type') }} as source_entity_type,
    {{ clean_string('origin_domain') }} as origin_domain,
    {{ clean_string('erp_account_number') }} as erp_account_number,
    {{ clean_string('posting_amount') }} as posting_amount,
    {{ clean_string('posting_amount_lcy') }} as posting_amount_lcy,
    {{ clean_string('posting_currency') }} as posting_currency,
    {{ clean_string('direction') }} as direction,
    {{ clean_string('book_date') }} as book_date,
    {{ clean_string('posting_time') }} as posting_time,
    {{ clean_string('erp_cost_center') }} as erp_cost_center,
    {{ clean_string('erp_inter_company') }} as erp_inter_company,
    {{ clean_string('erp_country') }} as erp_country,
    {{ clean_string('erp_customer_segment') }} as erp_customer_segment,
    {{ clean_string('erp_permanent_establishment') }} as erp_permanent_establishment,
    {{ clean_string('erp_product') }} as erp_product,
    {{ clean_string('erp_shortcut_dimension_7') }} as erp_shortcut_dimension_7,
    {{ clean_string('erp_shortcut_dimension_8') }} as erp_shortcut_dimension_8,
    {{ clean_string('ledger_erp_mapping_id') }} as ledger_erp_mapping_id,
    {{ clean_string('erp_description') }} as erp_description,
    {{ clean_string('erp_amount') }} as erp_amount,
    {{ clean_string('erp_amount_lcy') }} as erp_amount_lcy,
    {{ clean_string('erp_posting_date') }} as erp_posting_date,
    {{ clean_string('erp_document_date') }} as erp_document_date,
    {{ clean_string('reconciled_at') }} as reconciled_at,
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
            "ledger_bookkeeping_posted_transaction_postedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

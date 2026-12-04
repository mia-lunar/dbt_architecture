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
    _entityid as se_efaktura_invoice_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('invoice_receiver_id') }} as invoice_receiver_id,
    {{ clean_string('receiver_type') }} as receiver_type,
    {{ clean_string('invoice_id') }} as invoice_id,
    {{ clean_string('approved_by.actor_id') }} as approved_by_actor_id,
    {{ clean_string('approved_by.actor_type') }} as approved_by_actor_type,
    {{ clean_string('transfer_id') }} as transfer_id,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('invoice_payment_amount') }} as invoice_payment_amount,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('invoice_original_amount') }} as invoice_original_amount,
    {{ clean_string('ocr') }} as ocr,
    {{ clean_string('receiver_bg_number') }} as receiver_bg_number,
    {{ clean_string('giro_number') }} as giro_number,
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
            "payment_products_se_efaktura_invoice_invoicepaidv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

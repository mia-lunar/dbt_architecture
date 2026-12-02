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
    _entityid as invoice_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('invoice_id') }} as invoice_id,
    {{ clean_string('subscription_id') }} as subscription_id,
    {{ clean_string('transaction_id') }} as transaction_id,
    invoice_lines as invoice_lines,  -- array
    {{ clean_string('total_price') }} as total_price,
    {{ clean_string('currency') }} as currency,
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
            "subscription_invoice_invoicepaid",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

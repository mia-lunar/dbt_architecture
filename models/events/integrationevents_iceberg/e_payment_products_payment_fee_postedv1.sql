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
    _entityid as payment_fee_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('fee_id') }} as fee_id,
    {{ clean_string('payment_date') }} as payment_date,
    {{ clean_string('payment_id') }} as payment_id,
    {{ clean_string('payment_type') }} as payment_type,
    {{ clean_string('amount."value"') }} as amount_value,
    {{ clean_string('amount.currency') }} as amount_currency,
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
            "payment_products_payment_fee_postedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

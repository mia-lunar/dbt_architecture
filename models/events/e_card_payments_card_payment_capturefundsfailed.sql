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
    _entityid as card_payment_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('captureid') }} as captureid,
    {{ clean_string('reservationid') }} as reservationid,
    transactionamount."value" as transactionamount_value,
    {{ clean_string('transactionamount.currency') }} as transactionamount_currency,
    capturingamount."value" as capturingamount_value,
    {{ clean_string('capturingamount.currency') }} as capturingamount_currency,
    conversionrate as conversionrate,
    {{ clean_string('transactiondate') }} as transactiondate,
    {{ clean_string('postingdate') }} as postingdate,
    {{ clean_string('failurereason') }} as failurereason,
    fees as fees,  -- array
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
            "card_payments_card_payment_capturefundsfailed",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

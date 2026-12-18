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
    {{ clean_string('reservationid') }} as reservation_id,
    transactionamount."value" as transactionamount_value,
    {{ clean_string('transactionamount.currency') }} as transactionamount_currency,
    reservedamount."value" as reservedamount_value,
    {{ clean_string('reservedamount.currency') }} as reservedamount_currency,
    conversionrate as conversion_rate,
    {{ clean_string('transactiontime') }} as transaction_time,
    {{ clean_string('entrymode.panMode') }} as entrymode_panmode,
    {{ clean_string('entrymode.pinMode') }} as entrymode_pinmode,
    {{ clean_string('catlevel') }} as cat_level,
    {{ clean_string('tokenprovider') }} as token_provider,
    estimatedfees."value" as estimatedfees_value,
    {{ clean_string('estimatedfees.currency') }} as estimatedfees_currency,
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
            "card_payments_card_payment_fundsreserved",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

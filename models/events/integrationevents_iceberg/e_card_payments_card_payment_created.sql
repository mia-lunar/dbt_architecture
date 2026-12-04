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
    {{ clean_string('accountid') }} as account_id,
    {{ clean_string('acquirerbin') }} as acquirer_bin,
    {{ clean_string('cardid') }} as card_id,
    -- {{ clean_string('cardpaymentid') }} as card_payment_id,  -- hashed out: derived from _entityid (see card_payment_id above)
    {{ clean_string('merchant.id') }} as merchant_id,
    {{ clean_string('merchant."name"') }} as merchant_name,
    {{ clean_string('merchant.city') }} as merchant_city,
    {{ clean_string('merchant.country') }} as merchant_country,
    {{ clean_string('merchant.categoryCode') }} as merchant_categorycode,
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
            "card_payments_card_payment_created",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

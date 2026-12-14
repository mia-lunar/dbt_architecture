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
    _entityid as market_order_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('elwoodorderid') }} as elwood_order_id,
    {{ clean_string('orderid') }} as order_id,
    {{ clean_string('coinid') }} as coin_id,
    coinamount as coin_amount,
    coinunitprice.amount as coinunitprice_amount,
    {{ clean_string('coinunitprice.currency') }} as coinunitprice_currency,
    cashrequested.amount as cashrequested_amount,
    {{ clean_string('cashrequested.currency') }} as cashrequested_currency,
    fiatwithoutfeesinusercurrency.amount as fiatwithoutfeesinusercurrency_amount,
    {{ clean_string('fiatwithoutfeesinusercurrency.currency') }} as fiatwithoutfeesinusercurrency_currency,
    fiatwithfeesinusercurrency.amount as fiatwithfeesinusercurrency_amount,
    {{ clean_string('fiatwithfeesinusercurrency.currency') }} as fiatwithfeesinusercurrency_currency,
    exchangerate as exchange_rate,
    fee.amount as fee_amount,
    {{ clean_string('fee.currency') }} as fee_currency,
    feepercentage as fee_percentage,
    {{ clean_string('bankaccountid') }} as bank_account_id,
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
            "crypto_market_order_marketbuyordercompleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

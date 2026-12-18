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
    _entityid as user_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('bankaccountid') }} as bank_account_id,
    {{ clean_string('orderid') }} as order_id,
    exchangerate as exchange_rate,
    fee as fee,
    fiatwithfees as fiat_with_fees,
    -- {{ clean_string('userid') }} as user_id,  -- hashed out: derived from _entityid (see user_id above)
    averagecoinprice as average_coin_price,
    {{ clean_string('coinid') }} as coin_id,
    feepercentage as fee_percentage,
    {{ clean_string('currency') }} as currency,
    coinamount as coin_amount,
    fiatwithoutfees as fiat_without_fees,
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
            "crypto_user_forcesell",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

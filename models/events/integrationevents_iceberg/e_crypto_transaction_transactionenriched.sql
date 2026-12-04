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
    _entityid as transaction_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('lifecycleid') }} as lifecycle_id,
    {{ clean_string('localizabletitle') }} as localizable_title,
    {{ clean_string('iconurl') }} as icon_url,
    isbuyorder as is_buy_order,
    coinamount as coin_amount,
    coinunitprice.amount as coinunitprice_amount,
    {{ clean_string('coinunitprice.currency') }} as coinunitprice_currency,
    fee.amount as fee_amount,
    {{ clean_string('fee.currency') }} as fee_currency,
    fiatwithoutfeesinusercurrency.amount as fiatwithoutfeesinusercurrency_amount,
    {{ clean_string('fiatwithoutfeesinusercurrency.currency') }} as fiatwithoutfeesinusercurrency_currency,
    fiatwithfeesinusercurrency.amount as fiatwithfeesinusercurrency_amount,
    {{ clean_string('fiatwithfeesinusercurrency.currency') }} as fiatwithfeesinusercurrency_currency,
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
            "crypto_transaction_transactionenriched",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

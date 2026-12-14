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
    happenedat as happenedat,
    {{ clean_string('bankaccountid') }} as bankaccountid,
    {{ clean_string('orderid') }} as orderid,
    exchangerate as exchangerate,
    fee as fee,
    fiatwithfees as fiatwithfees,
    {{ clean_string('userid') }} as userid,
    averagecoinprice as averagecoinprice,
    {{ clean_string('coinid') }} as coinid,
    feepercentage as feepercentage,
    {{ clean_string('currency') }} as currency,
    coinamount as coinamount,
    fiatwithoutfees as fiatwithoutfees,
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

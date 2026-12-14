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
    {{ clean_string('orderid') }} as orderid,
    {{ clean_string('userid') }} as userid,
    {{ clean_string('receiveraccountid') }} as receiveraccountid,
    {{ clean_string('coinid') }} as coinid,
    {{ clean_string('currency') }} as currency,
    coinamount as coinamount,
    exchangerate as exchangerate,
    averagecoinprice as averagecoinprice,
    fiatwithoutfees as fiatwithoutfees,
    fiatwithfees as fiatwithfees,
    fee as fee,
    feepercentage as feepercentage,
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
            "crypto_user_forcesellv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

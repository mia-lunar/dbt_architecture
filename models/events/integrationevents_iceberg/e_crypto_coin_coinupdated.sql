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
    _entityid as coin_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    -- {{ clean_string('coinid') }} as coin_id,  -- hashed out: derived from _entityid (see coin_id above)
    {{ clean_string('cointicker') }} as coin_ticker,
    {{ clean_string('coinname') }} as coin_name,
    limited as limited,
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
            "crypto_coin_coinupdated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

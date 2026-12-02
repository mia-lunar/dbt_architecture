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
    _entityid as instruments_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('bloomberg_identifier') }} as bloomberg_identifier,
    {{ clean_string('snapshot_start_time') }} as snapshot_start_time,
    {{ clean_string('snapshot_time_zone') }} as snapshot_time_zone,
    last_price as last_price,
    {{ clean_string('currency') }} as currency,
    last_price_eod as last_price_eod,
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
            "treasury_instruments_foreignexchangeratev3",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

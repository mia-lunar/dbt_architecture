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
    _entityid as riskprofile_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('risksegment') }} as risk_segment,
    {{ clean_string('actor') }} as actor,
    {{ clean_string('reason') }} as reason,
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
            "riskprofile_riskprofilev2_profileremovedfromrisksegment",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

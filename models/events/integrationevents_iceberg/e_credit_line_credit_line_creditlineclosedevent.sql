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
    _entityid as credit_line_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('creditlineid') }} as credit_line_id,  -- hashed out: derived from _entityid (see credit_line_id above)
    {{ clean_string('applicationid') }} as application_id,
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('accountid') }} as account_id,
    {{ clean_string('reason') }} as reason,
    timestamp as timestamp,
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
            "credit_line_credit_line_creditlineclosedevent",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

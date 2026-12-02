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
    _entityid as conversation_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('message_id') }} as message_id,
    {{ clean_string('actor.id') }} as actor_id,
    {{ clean_string('actor."type"') }} as actor_type,
    {{ clean_string('text') }} as text,
    {{ clean_string('file_id') }} as file_id,
    {{ clean_string('language') }} as language,
    metadata as metadata,  -- array
    sources as sources,  -- array
    {{ clean_string('tool_call_id') }} as tool_call_id,
    tool_calls as tool_calls,  -- array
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
            "customer_support_conversation_messageadded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

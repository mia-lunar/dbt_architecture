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
    _entityid as case_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('case_id') }} as case_id,
    {{ clean_string('case_type') }} as case_type,
    {{ clean_string('definition_id') }} as definition_id,
    definition_version as definition_version,
    {{ clean_string('subject.id') }} as subject_id,
    {{ clean_string('subject.subject_type') }} as subject_subject_type,
    {{ clean_string('origin.domain') }} as origin_domain,
    {{ clean_string('origin.entity_type') }} as origin_entity_type,
    {{ clean_string('origin.entity_id') }} as origin_entity_id,
    {{ clean_string('actor.id') }} as actor_id,
    {{ clean_string('actor."type"') }} as actor_type,
    {{ clean_string('request_id') }} as request_id,
    event_time as event_time,
    event_sequence as event_sequence,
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
            "case_management_case_createdv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

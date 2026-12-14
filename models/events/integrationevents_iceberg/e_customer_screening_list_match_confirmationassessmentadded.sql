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
    _entityid as list_match_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('match.entity_id') }} as match_entity_id,
    {{ clean_string('match.relation_type') }} as match_relation_type,
    {{ clean_string('match.match_type') }} as match_match_type,
    {{ clean_string('match.list_profile_key') }} as match_list_profile_key,
    {{ clean_string('match.list_profile_id') }} as match_list_profile_id,
    {{ clean_string('match.list_id') }} as match_list_id,
    match.pair_update_time as match_pair_update_time,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('user_email') }} as user_email,
    escalated as escalated,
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
            "customer_screening_list_match_confirmationassessmentadded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

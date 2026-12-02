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
    _entityid as openbanking_user_activity_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('tpp_name') }} as tpp_name,
    scopes as scopes,  -- array
    connected_at as connected_at,
    {{ clean_string('user_type') }} as user_type,
    {{ clean_string('end_user_application_name') }} as end_user_application_name,
    {{ clean_string('use_case') }} as use_case,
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
            "open_banking_openbanking_user_activity_openbankingnewconnectionv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

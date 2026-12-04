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
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('externaluserid') }} as external_user_id,
    {{ clean_string('provider') }} as provider,
    {{ clean_string('phonenumber') }} as phone_number,
    {{ clean_string('lunaruserid') }} as lunar_user_id,
    {{ clean_string('countrycode') }} as country_code,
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
            "share_it_user_useronboarded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

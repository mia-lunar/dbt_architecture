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
    _entityid as consumer_onboarding_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('userrelationid') }} as user_relation_id,
    {{ clean_string('privateparty.PrivatePartyId') }} as privateparty_privatepartyid,
    {{ clean_string('privateparty.IdentityId') }} as privateparty_identityid,
    {{ clean_string('countrycode') }} as country_code,
    screens as screens,  -- array
    {{ clean_string('initiationtype') }} as initiation_type,
    {{ clean_string('redoby') }} as redo_by,
    {{ clean_string('message') }} as message,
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
            "onboarding_events_consumer_onboarding_consumeronboardingredoevent",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

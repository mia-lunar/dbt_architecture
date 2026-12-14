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
    _entityid as agreement_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('happenedat') }} as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    -- {{ clean_string('agreementid') }} as agreement_id,  -- hashed out: derived from _entityid (see agreement_id above)
    {{ clean_string('actor.ActorID') }} as actor_actorid,
    {{ clean_string('actor.ActorType') }} as actor_actortype,
    {{ clean_string('actor.OnBehalfOfUserID') }} as actor_onbehalfofuserid,
    {{ clean_string('actor.Description') }} as actor_description,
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
            "standingorder_agreement_standingorderagreementdeleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as reward_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('beneficiary_user_type') }} as beneficiary_user_type,
    {{ clean_string('beneficiary_user_id') }} as beneficiary_user_id,
    {{ clean_string('reward_type') }} as reward_type,
    {{ clean_string('reward_source') }} as reward_source,
    {{ clean_string('reward_source_id') }} as reward_source_id,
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
            "rewards_reward_rewardinitiated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

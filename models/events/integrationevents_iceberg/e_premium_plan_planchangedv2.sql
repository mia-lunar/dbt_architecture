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
    _entityid as plan_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('ownerid') }} as owner_id,
    {{ clean_string('ownertype') }} as owner_type,
    -- {{ clean_string('planid') }} as plan_id,  -- hashed out: derived from _entityid (see plan_id above)
    {{ clean_string('plantype') }} as plan_type,
    {{ clean_string('subscriptionid') }} as subscription_id,
    firstchargeat as first_charge_at,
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
            "premium_plan_planchangedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

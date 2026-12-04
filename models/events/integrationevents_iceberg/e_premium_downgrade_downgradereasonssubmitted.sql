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
    _entityid as downgrade_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('from_plan_id') }} as from_plan_id,
    {{ clean_string('to_plan_id') }} as to_plan_id,
    reasons as reasons,  -- array
    {{ clean_string('feedback') }} as feedback,
    plan_id_seq_num as plan_id_seq_num,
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
            "premium_downgrade_downgradereasonssubmitted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

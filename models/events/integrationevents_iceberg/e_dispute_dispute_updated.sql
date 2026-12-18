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
    _entityid as dispute_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('state') }} as state,
    {{ clean_string('amlreportid') }} as aml_report_id,
    types as types,  -- array
    modus as modus,  -- array
    {{ clean_string('counterpart') }} as counterpart,
    transactionids as transaction_ids, -- array
    {{ clean_string('assignee') }} as assignee,
    {{ clean_string('fundssecuredinternally') }} as funds_secured_internally,
    {{ clean_string('fundssecuredexternally') }} as funds_secured_externally,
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
            "dispute_dispute_updated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

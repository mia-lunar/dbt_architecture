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
    _entityid as account_automations_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('rule_id') }} as rule_id,
    {{ clean_string('rule_type') }} as rule_type,
    {{ clean_string('owner_id') }} as owner_id,
    {{ clean_string('sending_account_id') }} as sending_account_id,
    {{ clean_string('receiving_account_id') }} as receiving_account_id,
    {{ clean_string('percentage') }} as percentage,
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
            "transaction_overview_account_automations_createdv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

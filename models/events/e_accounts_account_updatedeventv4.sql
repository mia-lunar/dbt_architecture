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
    _entityid as account_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('account_id') }} as account_id,
    owners as owners,  -- array
    {{ clean_string('currency') }} as currency,
    {{ clean_string('state') }} as state,
    {{ clean_string('ledger_system') }} as ledger_system,
    {{ clean_string('ledger_system_account_type') }} as ledger_system_account_type,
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
            "accounts_account_updatedeventv4",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

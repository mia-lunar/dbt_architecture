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
    _entityid as transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('origin.domain') }} as origin_domain,
    {{ clean_string('origin.entity_type') }} as origin_entity_type,
    {{ clean_string('origin.entity_id') }} as origin_entity_id,
    -- {{ clean_string('transfer_id') }} as transfer_id,
    {{ clean_string('bookkeeping_type') }} as bookkeeping_type,
    {{ clean_string('"from".id') }} as from_id,
    {{ clean_string('"from"."type"') }} as from_type,
    {{ clean_string('"to".id') }} as to_id,
    {{ clean_string('"to"."type"') }} as to_type,
    {{ clean_string('amount."value"') }} as amount_value,
    {{ clean_string('amount.currency') }} as amount_currency,
    {{ clean_string('ledger_system') }} as ledger_system,
    posting_time as posting_time,
    value_time as value_time,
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
            "ledger_transfers_transfer_bookkeepingtypesetv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

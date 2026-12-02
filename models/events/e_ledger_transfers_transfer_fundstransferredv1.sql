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
    {{ clean_string('ledger_system') }} as ledger_system,
    -- {{ clean_string('transfer_id') }} as transfer_id,
    {{ clean_string('"from".id') }} as from_id,
    {{ clean_string('"from"."type"') }} as from_type,
    {{ clean_string('"to".id') }} as to_id,
    {{ clean_string('"to"."type"') }} as to_type,
    {{ clean_string('amount."value"') }} as amount_value,
    {{ clean_string('amount.currency') }} as amount_currency,
    reservation_settlement as reservation_settlement,
    posting_time as posting_time,
    value_time as value_time,
    {{ clean_string('balance_check') }} as balance_check,
    {{ clean_string('reserved_amount."value"') }} as reserved_amount_value,
    {{ clean_string('reserved_amount.currency') }} as reserved_amount_currency,
    {{ clean_string('balance_change_id') }} as balance_change_id,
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
            "ledger_transfers_transfer_fundstransferredv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

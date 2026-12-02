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
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('transfer_type') }} as transfer_type,
    {{ clean_string('external_transfer_id') }} as external_transfer_id,
    {{ clean_string('organization_id') }} as organization_id,
    {{ clean_string('sender_account_id') }} as sender_account_id,
    {{ clean_string('sender_account_number') }} as sender_account_number,
    {{ clean_string('receiver_account_number') }} as receiver_account_number,
    {{ clean_string('sender_message') }} as sender_message,
    {{ clean_string('short_receiver_message') }} as short_receiver_message,
    long_receiver_message as long_receiver_message,  -- array
    amount."value" as amount_value,
    {{ clean_string('amount.currency') }} as amount_currency,
    violations as violations,  -- array
    violation_reasons as violation_reasons,  -- array
    {{ clean_string('receiver_bankgiro_number') }} as receiver_bankgiro_number,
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
            "banking_services_transfer_rejectedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

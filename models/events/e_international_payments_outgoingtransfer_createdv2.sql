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
    _entityid as outgoingtransfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer.id') }} as transfer_id,
    {{ clean_string('transfer.receiver_name') }} as transfer_receiver_name,
    transfer.receiver_address as transfer_receiver_address,  -- array
    {{ clean_string('transfer.receiver_account_number') }} as transfer_receiver_account_number,
    {{ clean_string('transfer.receiver_bic') }} as transfer_receiver_bic,
    transfer.message as transfer_message,  -- array
    {{ clean_string('transfer.sender_account_id') }} as transfer_sender_account_id,
    {{ clean_string('transfer.sender_title') }} as transfer_sender_title,
    {{ clean_string('transfer.transfer_amount."value"') }} as transfer_transfer_amount_value,
    {{ clean_string('transfer.transfer_amount.currency') }} as transfer_transfer_amount_currency,
    {{ clean_string('actor.id') }} as actor_id,
    {{ clean_string('actor."type"') }} as actor_type,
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
            "international_payments_outgoingtransfer_createdv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

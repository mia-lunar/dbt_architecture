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
    _entityid as incoming_transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer.id') }} as transfer_id,
    {{ clean_string('transfer.tracking_references.end_to_end_id') }} as transfer_tracking_references_end_to_end_id,
    {{ clean_string('transfer.tracking_references.sender_reference_id') }} as transfer_tracking_references_sender_reference_id,
    {{ clean_string('transfer.tracking_references.instruction_id') }} as transfer_tracking_references_instruction_id,
    {{ clean_string('transfer.tracking_references.uetr') }} as transfer_tracking_references_uetr,
    {{ clean_string('transfer.sender_name') }} as transfer_sender_name,
    transfer.sender_address as transfer_sender_address,  -- array
    {{ clean_string('transfer.sender_account_number') }} as transfer_sender_account_number,
    {{ clean_string('transfer.sender_bic') }} as transfer_sender_bic,
    transfer.sender_message as transfer_sender_message,  -- array
    {{ clean_string('transfer."type"') }} as transfer_type,
    {{ clean_string('transfer.receiver_name') }} as transfer_receiver_name,
    transfer.receiver_address as transfer_receiver_address,  -- array
    {{ clean_string('transfer.receiver_account_number') }} as transfer_receiver_account_number,
    {{ clean_string('transfer.receiver_bic') }} as transfer_receiver_bic,
    {{ clean_string('transfer.transfer_amount."value"') }} as transfer_transfer_amount_value,
    {{ clean_string('transfer.transfer_amount.currency') }} as transfer_transfer_amount_currency,
    {{ clean_string('transfer.cost_type') }} as transfer_cost_type,
    {{ clean_string('transfer.payload_file_reference') }} as transfer_payload_file_reference,
    {{ clean_string('correspondent_reference_id') }} as correspondent_reference_id,
    {{ clean_string('booking_time') }} as booking_time,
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
            "international_payments_incomingtransfer_reconciledv3",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

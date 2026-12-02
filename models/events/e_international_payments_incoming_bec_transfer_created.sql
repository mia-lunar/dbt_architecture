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
    _entityid as incoming_bec_transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer.id') }} as transfer_id,
    {{ clean_string('transfer.bec_id') }} as transfer_bec_id,
    {{ clean_string('transfer.bec_reference') }} as transfer_bec_reference,
    {{ clean_string('transfer.posting_time') }} as transfer_posting_time,
    {{ clean_string('transfer.sender_name') }} as transfer_sender_name,
    transfer.sender_address as transfer_sender_address,  -- array
    {{ clean_string('transfer.sender_account_number') }} as transfer_sender_account_number,
    {{ clean_string('transfer.sender_bic') }} as transfer_sender_bic,
    transfer.sender_message as transfer_sender_message,  -- array
    {{ clean_string('transfer.receiver_name') }} as transfer_receiver_name,
    transfer.receiver_address as transfer_receiver_address,  -- array
    {{ clean_string('transfer.receiver_account_number') }} as transfer_receiver_account_number,
    {{ clean_string('transfer.receiver_bic') }} as transfer_receiver_bic,
    {{ clean_string('transfer.receiver_account_id') }} as transfer_receiver_account_id,
    {{ clean_string('transfer.settlement_amount."value"') }} as transfer_settlement_amount_value,
    {{ clean_string('transfer.settlement_amount.currency') }} as transfer_settlement_amount_currency,
    {{ clean_string('transfer.instructed_amount."value"') }} as transfer_instructed_amount_value,
    {{ clean_string('transfer.instructed_amount.currency') }} as transfer_instructed_amount_currency,
    {{ clean_string('transfer.cost_type') }} as transfer_cost_type,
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
            "international_payments_incoming_bec_transfer_created",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

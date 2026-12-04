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
    {{ clean_string('origin.domain') }} as origin_domain,
    {{ clean_string('origin.entity_type') }} as origin_entity_type,
    {{ clean_string('origin.entity_id') }} as origin_entity_id,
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
    {{ clean_string('fee_account_id') }} as fee_account_id,
    {{ clean_string('posted_amount."value"') }} as posted_amount_value,
    {{ clean_string('posted_amount.currency') }} as posted_amount_currency,
    {{ clean_string('conversion_rate') }} as conversion_rate,
    {{ clean_string('fx_fee_amount."value"') }} as fx_fee_amount_value,
    {{ clean_string('fx_fee_amount.currency') }} as fx_fee_amount_currency,
    {{ clean_string('processing_fee_amount."value"') }} as processing_fee_amount_value,
    {{ clean_string('processing_fee_amount.currency') }} as processing_fee_amount_currency,
    {{ clean_string('correspondent_fx_fee_amount."value"') }} as correspondent_fx_fee_amount_value,
    {{ clean_string('correspondent_fx_fee_amount.currency') }} as correspondent_fx_fee_amount_currency,
    {{ clean_string('correspondent') }} as correspondent,
    {{ clean_string('posting_settlement.posting_id') }} as posting_settlement_posting_id,
    {{ clean_string('posting_settlement.posting_time') }} as posting_settlement_posting_time,
    {{ clean_string('posting_settlement.value_time') }} as posting_settlement_value_time,
    {{ clean_string('posting_settlement.ledger_type') }} as posting_settlement_ledger_type,
    {{ clean_string('posting_fx_sell.posting_id') }} as posting_fx_sell_posting_id,
    {{ clean_string('posting_fx_sell.posting_time') }} as posting_fx_sell_posting_time,
    {{ clean_string('posting_fx_sell.value_time') }} as posting_fx_sell_value_time,
    {{ clean_string('posting_fx_sell.ledger_type') }} as posting_fx_sell_ledger_type,
    {{ clean_string('posting_fx_buy.posting_id') }} as posting_fx_buy_posting_id,
    {{ clean_string('posting_fx_buy.posting_time') }} as posting_fx_buy_posting_time,
    {{ clean_string('posting_fx_buy.value_time') }} as posting_fx_buy_value_time,
    {{ clean_string('posting_fx_buy.ledger_type') }} as posting_fx_buy_ledger_type,
    {{ clean_string('posting_fee.posting_id') }} as posting_fee_posting_id,
    {{ clean_string('posting_fee.posting_time') }} as posting_fee_posting_time,
    {{ clean_string('posting_fee.value_time') }} as posting_fee_value_time,
    {{ clean_string('posting_fee.ledger_type') }} as posting_fee_ledger_type,
    {{ clean_string('transfer_type') }} as transfer_type,
    {{ clean_string('tracking_references.end_to_end_id') }} as tracking_references_end_to_end_id,
    {{ clean_string('tracking_references.external_transaction_id') }} as tracking_references_external_transaction_id,
    {{ clean_string('tracking_references.instruction_id') }} as tracking_references_instruction_id,
    {{ clean_string('tracking_references.uetr') }} as tracking_references_uetr,
    {{ clean_string('correspondent_reference_id') }} as correspondent_reference_id,
    {{ clean_string('transaction_id') }} as transaction_id,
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
            "international_payments_outgoingtransfer_postedv5",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

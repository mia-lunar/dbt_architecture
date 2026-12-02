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
    _entityid as se_swish_credit_payment_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer_id') }} as transfer_id,
    {{ clean_string('transfer_details.receiver_name') }} as transfer_details_receiver_name,
    {{ clean_string('transfer_details.receiver_ultimate_name') }} as transfer_details_receiver_ultimate_name,
    {{ clean_string('transfer_details.receiver_account') }} as transfer_details_receiver_account,
    {{ clean_string('transfer_details.receiver_bic') }} as transfer_details_receiver_bic,
    {{ clean_string('transfer_details.receiver_alias') }} as transfer_details_receiver_alias,
    {{ clean_string('transfer_details.sender_name') }} as transfer_details_sender_name,
    {{ clean_string('transfer_details.sender_ultimate_name') }} as transfer_details_sender_ultimate_name,
    {{ clean_string('transfer_details.sender_account') }} as transfer_details_sender_account,
    {{ clean_string('transfer_details.sender_alias') }} as transfer_details_sender_alias,
    {{ clean_string('transfer_details.sender_bic') }} as transfer_details_sender_bic,
    {{ clean_string('transfer_details.sender_message') }} as transfer_details_sender_message,
    {{ clean_string('transfer_details.payment_instrument') }} as transfer_details_payment_instrument,
    {{ clean_string('transfer_details.purpose_category') }} as transfer_details_purpose_category,
    {{ clean_string('transfer_details.purpose_code') }} as transfer_details_purpose_code,
    {{ clean_string('transfer_details.transfer_ids.end_to_end_id') }} as transfer_details_transfer_ids_end_to_end_id,
    {{ clean_string('transfer_details.transfer_ids.instruction_id') }} as transfer_details_transfer_ids_instruction_id,
    {{ clean_string('transfer_details.transfer_ids.transaction_reference') }} as transfer_details_transfer_ids_transaction_reference,
    {{ clean_string('transfer_details.transfer_ids.transaction_id') }} as transfer_details_transfer_ids_transaction_id,
    {{ clean_string('transfer_details.amount."value"') }} as transfer_details_amount_value,
    {{ clean_string('transfer_details.amount.currency') }} as transfer_details_amount_currency,
    {{ clean_string('enrollment_id') }} as enrollment_id,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('posting_id') }} as posting_id,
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
            "payment_products_se_swish_credit_payment_postedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

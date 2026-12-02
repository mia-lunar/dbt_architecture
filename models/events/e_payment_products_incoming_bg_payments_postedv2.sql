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
    _entityid as incoming_bg_payments_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer.id') }} as transfer_id,
    {{ clean_string('transfer.payment_type') }} as transfer_payment_type,
    {{ clean_string('transfer.sender_message') }} as transfer_sender_message,
    {{ clean_string('transfer.creditor_clearing_number') }} as transfer_creditor_clearing_number,
    {{ clean_string('transfer.creditor_account_number') }} as transfer_creditor_account_number,
    {{ clean_string('transfer.creditor_bg_number') }} as transfer_creditor_bg_number,
    {{ clean_string('transfer.creditor_account_id') }} as transfer_creditor_account_id,
    {{ clean_string('transfer.debtor_clearing_number') }} as transfer_debtor_clearing_number,
    {{ clean_string('transfer.debtor_account_number') }} as transfer_debtor_account_number,
    {{ clean_string('transfer.debtor_bg_number') }} as transfer_debtor_bg_number,
    {{ clean_string('transfer.transfer_amount."value"') }} as transfer_transfer_amount_value,
    {{ clean_string('transfer.transfer_amount.currency') }} as transfer_transfer_amount_currency,
    transfer.value_date as transfer_value_date,
    {{ clean_string('transfer.ocr_reference') }} as transfer_ocr_reference,
    {{ clean_string('transfer.debtor_name') }} as transfer_debtor_name,
    {{ clean_string('transfer.debtor_name_co') }} as transfer_debtor_name_co,
    {{ clean_string('transfer.debtor_address_line') }} as transfer_debtor_address_line,
    {{ clean_string('transfer.debtor_postal_code') }} as transfer_debtor_postal_code,
    {{ clean_string('transfer.debtor_town') }} as transfer_debtor_town,
    {{ clean_string('transfer.debtor_country') }} as transfer_debtor_country,
    {{ clean_string('transfer.debtor_country_code') }} as transfer_debtor_country_code,
    {{ clean_string('transfer.organisation_number') }} as transfer_organisation_number,
    {{ clean_string('posting_id') }} as posting_id,
    posting_time as posting_time,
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
            "payment_products_incoming_bg_payments_postedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

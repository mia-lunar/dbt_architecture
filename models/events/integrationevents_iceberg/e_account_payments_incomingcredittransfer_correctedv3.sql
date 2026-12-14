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
    _entityid as incomingcredittransfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string("payment.payment_id") }} as payment_payment_id,
    {{ clean_string("payment.short_receiver_message") }} as payment_short_receiver_message,
    {{ clean_string("payment.sender_account_number") }} as payment_sender_account_number,
    {{ clean_string("payment.receiver_account_id") }} as payment_receiver_account_id,
    {{ clean_string("payment.receiver_account_number") }} as payment_receiver_account_number,
    {{ clean_string("payment.bank_reference") }} as payment_bank_reference,
    {{ clean_string("payment.sender_postal_address.country_sub_division") }} as payment_sender_postal_address_country_sub_division,
    {{ clean_string("payment.sender_postal_address.post_code") }} as payment_sender_postal_address_post_code,
    {{ clean_string("payment.sender_postal_address.town_name") }} as payment_sender_postal_address_town_name,
    {{ clean_string("payment.amount.value") }} as payment_amount_value,
    {{ clean_string("payment.currency") }} as payment_currency,
    {{ clean_string("payment.country") }} as payment_country,
    {{ clean_string("payment.clearing") }} as payment_clearing,
    {{ clean_string("correction_amount.value") }} as correction_amount_value,
    {{ clean_string("correction_transaction_id") }} as correction_transaction_id,
    {{ clean_string("correction_clearing_transaction_id") }} as correction_clearing_transaction_id,
    value_time,
    posting_time,
    {{ clean_string("reason") }} as reason,
    payment.long_receiver_message as payment_long_receiver_message,  -- array
    payment.sender_postal_address."name" as payment_sender_postal_address_name,  -- array
    payment.sender_postal_address.street_name as payment_sender_postal_address_street_name,  -- array
    payment.sender_postal_address_unstructured as payment_sender_postal_address_unstructured,  -- array
    payment.details as payment_details,  -- array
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
            "account_payments_incomingcredittransfer_correctedv3",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

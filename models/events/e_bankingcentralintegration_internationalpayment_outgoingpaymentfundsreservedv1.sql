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
    _entityid as internationalpayment_id,
    _domain,
    _entitytype,
    _eventname,
    happened_at as payload_happened_at,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('reserved_amount_in_account_currency.amount') }} as reserved_amount_in_account_currency_amount,
    {{ clean_string('reserved_amount_in_account_currency.currency') }} as reserved_amount_in_account_currency_currency,
    {{ clean_string('estimated_exchange_rate') }} as estimated_exchange_rate,
    {{ clean_string('payment_amount.amount') }} as payment_amount_amount,
    {{ clean_string('payment_amount.currency') }} as payment_amount_currency,
    {{ clean_string('sender_account_id') }} as sender_account_id,
    {{ clean_string('sender_title') }} as sender_title,
    {{ clean_string('receiver_type') }} as receiver_type,
    {{ clean_string('receiver_iban') }} as receiver_iban,
    {{ clean_string('receiver_international_account_info.account_number') }} as receiver_international_account_info_account_number,
    {{ clean_string('receiver_international_account_info.bic') }} as receiver_international_account_info_bic,
    {{ clean_string('receiver_name') }} as receiver_name,
    receiver_address as receiver_address,  -- array
    receiver_message as receiver_message,  -- array
    {{ clean_string('receiver_country') }} as receiver_country,
    {{ clean_string('receiver_bank_name') }} as receiver_bank_name,
    {{ clean_string('receiver_bank_address') }} as receiver_bank_address,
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
            "bankingcentralintegration_internationalpayment_outgoingpaymentfundsreservedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

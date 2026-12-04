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
    _entityid as outgoing_credit_transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('payment.payment_id') }} as payment_payment_id,
    {{ clean_string('payment.initiating_actor.id') }} as payment_initiating_actor_id,
    {{ clean_string('payment.initiating_actor."type"') }} as payment_initiating_actor_type,
    {{ clean_string('payment.initiating_actor.on_behalf_of_user_id') }} as payment_initiating_actor_on_behalf_of_user_id,
    {{ clean_string('payment.initiating_actor.description') }} as payment_initiating_actor_description,
    {{ clean_string('payment.sender_message') }} as payment_sender_message,
    {{ clean_string('payment.short_receiver_message') }} as payment_short_receiver_message,
    payment.long_receiver_message as payment_long_receiver_message,  -- array
    {{ clean_string('payment.sender_account_id') }} as payment_sender_account_id,
    {{ clean_string('payment.sender_account_number') }} as payment_sender_account_number,
    {{ clean_string('payment.receiver_account_number') }} as payment_receiver_account_number,
    payment.details as payment_details,  -- array
    {{ clean_string('payment.amount."value"') }} as payment_amount_value,
    {{ clean_string('payment.currency') }} as payment_currency,
    {{ clean_string('payment.country') }} as payment_country,
    {{ clean_string('payment.clearing') }} as payment_clearing,
    payment.payment_date as payment_payment_date,
    {{ clean_string('payment.origin.domain') }} as payment_origin_domain,
    {{ clean_string('payment.origin.entity_type') }} as payment_origin_entity_type,
    {{ clean_string('payment.origin.entity_id') }} as payment_origin_entity_id,
    payment.is_future as payment_is_future,
    {{ clean_string('payment.desired_service_level') }} as payment_desired_service_level,
    {{ clean_string('payment.assigned_service_level') }} as payment_assigned_service_level,
    {{ clean_string('payment.creditor_name') }} as payment_creditor_name,
    {{ clean_string('failure_transaction_id') }} as failure_transaction_id,
    {{ clean_string('failure_clearing_transaction_id') }} as failure_clearing_transaction_id,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('denied_by_screening_reason.localize_key') }} as denied_by_screening_reason_localize_key,
    denied_by_screening_reason.args as denied_by_screening_reason_args,  -- array
    {{ clean_string('denied_by_screening_reason_code') }} as denied_by_screening_reason_code,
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
            "account_payments_outgoingcredittransfer_failedv3",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

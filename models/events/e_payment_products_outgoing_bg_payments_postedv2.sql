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
    _entityid as outgoing_bg_payments_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transfer.id') }} as transfer_id,
    {{ clean_string('transfer.receiver_number') }} as transfer_receiver_number,
    {{ clean_string('transfer.receiver_reference_text') }} as transfer_receiver_reference_text,
    {{ clean_string('transfer.sender_account_id') }} as transfer_sender_account_id,
    {{ clean_string('transfer.transfer_amount."value"') }} as transfer_transfer_amount_value,
    {{ clean_string('transfer.transfer_amount.currency') }} as transfer_transfer_amount_currency,
    {{ clean_string('transfer.payment_type') }} as transfer_payment_type,
    {{ clean_string('transfer.actor.id') }} as transfer_actor_id,
    {{ clean_string('transfer.actor."type"') }} as transfer_actor_type,
    {{ clean_string('transfer.origin.domain') }} as transfer_origin_domain,
    {{ clean_string('transfer.origin.entity_type') }} as transfer_origin_entity_type,
    {{ clean_string('transfer.origin.entity_id') }} as transfer_origin_entity_id,
    {{ clean_string('posting_id') }} as posting_id,
    posting_timestamp as posting_timestamp,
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
            "payment_products_outgoing_bg_payments_postedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

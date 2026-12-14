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
    _entityid as plusgirot_payment_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('payment.id') }} as payment_id,
    {{ clean_string('payment.source_account_id') }} as payment_source_account_id,
    {{ clean_string('payment.amount') }} as payment_amount,
    {{ clean_string('payment.currency') }} as payment_currency,
    {{ clean_string('payment.ocr') }} as payment_ocr,
    {{ clean_string('payment.plusgirot_number') }} as payment_plusgirot_number,
    {{ clean_string('payment.execution_date') }} as payment_execution_date,
    {{ clean_string('payment.actor.id') }} as payment_actor_id,
    {{ clean_string('payment.actor."type"') }} as payment_actor_type,
    {{ clean_string('payment.actor.on_behalf_of_user_id') }} as payment_actor_on_behalf_of_user_id,
    {{ clean_string('payment.actor.description') }} as payment_actor_description,
    {{ clean_string('payment.message') }} as payment_message,
    {{ clean_string('payment.origin.domain') }} as payment_origin_domain,
    {{ clean_string('payment.origin.entity_type') }} as payment_origin_entity_type,
    {{ clean_string('payment.origin.entity_id') }} as payment_origin_entity_id,
    {{ clean_string('happened_at') }} as payload_happened_at,
    {{ clean_string('transfer_id') }} as transfer_id,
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
            "payment_products_plusgirot_payment_completedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

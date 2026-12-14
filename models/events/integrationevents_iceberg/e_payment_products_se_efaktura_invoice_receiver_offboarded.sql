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
    _entityid as se_efaktura_invoice_receiver_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('invoice_receiver_id') }} as invoice_receiver_id,
    {{ clean_string('receiver_type') }} as receiver_type,
    {{ clean_string('actor.actor_id') }} as actor_actor_id,
    {{ clean_string('actor.actor_type') }} as actor_actor_type,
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
            "payment_products_se_efaktura_invoice_receiver_offboarded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

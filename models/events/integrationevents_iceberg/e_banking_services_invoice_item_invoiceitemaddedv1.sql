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
    _entityid as invoice_item_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('item.id') }} as item_id,
    {{ clean_string('item.organisation_id') }} as item_organisation_id,
    {{ clean_string('item."group".id') }} as item_group_id,
    {{ clean_string('item."group"."type"') }} as item_group_type,
    {{ clean_string('item."type"') }} as item_type,
    item.invoice_time as item_invoice_time,
    {{ clean_string('item."value"') }} as item_value,
    {{ clean_string('item.tags.posting_type') }} as item_tags_posting_type,
    {{ clean_string('item.tags.currency') }} as item_tags_currency,
    {{ clean_string('item.tags.direction') }} as item_tags_direction,
    {{ clean_string('item.tags.internal_type') }} as item_tags_internal_type,
    {{ clean_string('item.tags.adjustment_type') }} as item_tags_adjustment_type,
    {{ clean_string('item.tags.mobile_payment_type') }} as item_tags_mobile_payment_type,
    {{ clean_string('item.tags.scheme_type') }} as item_tags_scheme_type,
    {{ clean_string('item.tags.assignment') }} as item_tags_assignment,
    item.unstructured_tags.unstructured_tags as item_unstructured_tags_unstructured_tags,  -- array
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
            "banking_services_invoice_item_invoiceitemaddedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

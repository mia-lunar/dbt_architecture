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
    _entityid as subscription_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('owner_id') }} as owner_id,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('product_id') }} as product_id,
    {{ clean_string('product_family') }} as product_family,
    {{ clean_string('frequency') }} as frequency,
    {{ clean_string('product_charge_id') }} as product_charge_id,
    {{ clean_string('first_charge_date') }} as first_charge_date,
    {{ clean_string('upcoming_price') }} as upcoming_price,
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
            "subscription_subscription_subscriptioncreatedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

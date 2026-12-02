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
    _entityid as bill_management_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('bill_id') }} as bill_id,
    {{ clean_string('bill_type') }} as bill_type,
    {{ clean_string('bill_origin') }} as bill_origin,
    {{ clean_string('owner_id') }} as owner_id,
    {{ clean_string('owner_type') }} as owner_type,
    {{ clean_string('country_code') }} as country_code,
    created_at as created_at,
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
            "domestic_payments_bill_management_billcreatedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

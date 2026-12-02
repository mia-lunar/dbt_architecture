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
    _entityid as swish_enrollment_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('enrollment_id') }} as enrollment_id,
    {{ clean_string('owner_id') }} as owner_id,
    {{ clean_string('swish_identifier') }} as swish_identifier,
    {{ clean_string('swish_alias.country_code') }} as swish_alias_country_code,
    {{ clean_string('swish_alias.phone_number') }} as swish_alias_phone_number,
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
            "payment_products_swish_enrollment_userenrollmentcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as company_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('companyid') }} as company_id,  -- hashed out: derived from _entityid (see company_id above)
    {{ clean_string('companyaddress.coaddress') }} as co_address,
    {{ clean_string('companyaddress.streetname') }} as street_name,
    {{ clean_string('companyaddress.streetnumber') }} as street_number,
    {{ clean_string('companyaddress.floor') }} as floor,
    {{ clean_string('companyaddress.placename') }} as place_name,
    {{ clean_string('companyaddress.postalcode') }} as postal_code,
    {{ clean_string('companyaddress.city') }} as city,
    {{ clean_string('companyaddress.country') }} as country,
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
            "company_company_companyaddressupdated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

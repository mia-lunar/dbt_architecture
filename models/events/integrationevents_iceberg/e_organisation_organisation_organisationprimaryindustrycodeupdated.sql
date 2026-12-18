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
    _entityid as organisation_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('organisationid') }} as organisation_id,  -- hashed out: derived from _entityid (see organisation_id above)
    {{ clean_string('primaryindustrycode."Value"') }} as primaryindustrycode_value,
    {{ clean_string('primaryindustrycode.Description') }} as primaryindustrycode_description,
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
            "organisation_organisation_organisationprimaryindustrycodeupdated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

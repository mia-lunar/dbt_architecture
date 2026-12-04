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
    _entityid as list_match_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('list_category') }} as list_category,
    {{ clean_string('rank_score') }} as rank_score,
    {{ clean_string('rank_string') }} as rank_string,
    {{ clean_string('category') }} as category,
    {{ clean_string('category_description') }} as category_description,
    source_lists as source_lists,  -- array
    {{ clean_string('names.first_name') }} as names_first_name,
    {{ clean_string('names.last_name') }} as names_last_name,
    names.aliases as names_aliases,  -- array
    date_of_births as date_of_births,  -- array
    {{ clean_string('generated_date_of_birth') }} as generated_date_of_birth,
    {{ clean_string('place_of_birth') }} as place_of_birth,
    {{ clean_string('further_information') }} as further_information,
    locations as locations,  -- array
    citizenships as citizenships,  -- array
    companies as companies,  -- array
    links as links,  -- array
    external_sources as external_sources,  -- array
    identifications as identifications,  -- array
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
            "customer_screening_list_match_detailsadded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

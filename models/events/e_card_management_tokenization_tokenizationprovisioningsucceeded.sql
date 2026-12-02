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
    _entityid as tokenization_id,
    _domain,
    _entitytype,
    _eventname,
    happened_at as payload_happened_at,
    {{ clean_string('card_id') }} as card_id,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('masked_pan') }} as masked_pan,
    {{ clean_string('card_type') }} as card_type,
    {{ clean_string('card_design') }} as card_design,
    {{ clean_string('provider') }} as provider,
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
            "card_management_tokenization_tokenizationprovisioningsucceeded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

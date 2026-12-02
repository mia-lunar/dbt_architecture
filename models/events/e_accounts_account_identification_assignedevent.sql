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
    _entityid as account_identification_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('account_id') }} as account_id,
    -- {{ clean_string('account_identification.id') }} as account_identification_id,
    {{ clean_string('account_identification.domestic_account_number') }} as account_identification_domestic_account_number,
    {{ clean_string('account_identification.bban') }} as account_identification_bban,
    {{ clean_string('account_identification.iban') }} as account_identification_iban,
    {{ clean_string('account_identification.clearing_country') }} as account_identification_clearing_country,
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
            "accounts_account_identification_assignedevent",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

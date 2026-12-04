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
    _entityid as coworker_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('coworkerid') }} as coworker_id,  -- hashed out: derived from _entityid (see coworker_id above)
    {{ clean_string('identityid') }} as identity_id,
    {{ clean_string('companyid') }} as company_id,
    {{ clean_string('accountid') }} as account_id,
    {{ clean_string('countrycode') }} as country_code,
    monthlylimit.amount as monthlylimit_amount,
    {{ clean_string('monthlylimit.currency') }} as monthlylimit_currency,
    {{ clean_string('email') }} as email,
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
            "coworker_coworker_coworkerapproved",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

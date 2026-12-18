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
    _entityid as account_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string("id") }} as account_id,  -- hashed out: derived from _entityid (see account_id above)
    {{ clean_string("owner.id") }} as owner_id,
    {{ clean_string("owner.type") }} as owner_type,
    {{ clean_string("accountidentifications.bic") }} as account_identifications_bic,
    {{ clean_string("accountidentifications.bban") }} as account_identifications_bban,
    {{ clean_string("accountidentifications.iban") }} as account_identifications_iban,
    {{ clean_string("accountidentifications.domesticaccountnumber") }} as account_identifications_domestic_account_number,
    {{ clean_string("accountsystem") }} as account_system,
    {{ clean_string("currencycode") }} as currency_code,
    {{ clean_string("countrycode") }} as country_code,
    {{ clean_string("accountcategory") }} as account_category,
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
            "account_management_accountv2_accountcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

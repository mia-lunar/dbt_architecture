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
    -- {{ clean_string("accountid") }} as account_id,
    {{ clean_string("newaccountowner.id") }} as new_account_owner_id,
    {{ clean_string("newaccountowner.type") }} as new_account_owner_type,
    {{ clean_string("formeraccountowner.id") }} as former_account_owner_id,
    {{ clean_string("formeraccountowner.type") }} as former_account_owner_type,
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
            "account_management_accountv2_accountownershipupdated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as debtcollection_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('usertype') }} as user_type,
    {{ clean_string('originalaccountid') }} as original_account_id,
    originalbalance.amount as originalbalance_amount,
    {{ clean_string('originalbalance.currency') }} as originalbalance_currency,
    {{ clean_string('originalaccounttype') }} as original_account_type,
    {{ clean_string('reservationid') }} as reservation_id,
    {{ clean_string('debtcollectionaccountid') }} as debt_collection_account_id,
    {{ clean_string('debtcollectionaccountnumber') }} as debt_collection_account_number,
    created as created_at,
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
            "overdraft_debtcollection_debtcollectioncreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as savings_account_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('id') }} as payload_id,
    createdat as createdat,
    locksat as locksat,
    unlocksat as unlocksat,
    {{ clean_string('userid') }} as userid,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('bankaccountid') }} as bankaccountid,
    interestrate as interestrate,
    {{ clean_string('fundingbankaccountid') }} as fundingbankaccountid,
    initialfundedamount as initialfundedamount,
    locktermmonths as locktermmonths,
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
            "term_deposit_savings_account_savingsaccountcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

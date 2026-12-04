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
    createdat as created_at,
    locksat as locks_at,
    unlocksat as unlocks_at,
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('bankaccountid') }} as bank_account_id,
    interestrate as interest_rate,
    {{ clean_string('fundingbankaccountid') }} as funding_bank_account_id,
    initialfundedamount as initial_funded_amount,
    locktermmonths as lock_term_months,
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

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
    _entityid as loan_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('loan_id') }} as loan_id,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('loan_account_id') }} as loan_account_id,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('loan_remainder') }} as loan_remainder,
    {{ clean_string('completed_percent') }} as completed_percent,
    {{ clean_string('interest') }} as interest,
    payment_date as payment_date,
    timestamp as timestamp,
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
            "legacy_loan_management_loan_amortizationpaymentcompleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

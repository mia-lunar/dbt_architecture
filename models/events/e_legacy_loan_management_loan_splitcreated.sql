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
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('application_id') }} as application_id,
    {{ clean_string('pay_later_id') }} as pay_later_id,
    {{ clean_string('transaction_id') }} as transaction_id,
    -- {{ clean_string('loan_id') }} as loan_id,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('amount_currency') }} as amount_currency,
    created_date as created_date,
    end_date as end_date,
    number_of_payments as number_of_payments,
    {{ clean_string('monthly_payment') }} as monthly_payment,
    {{ clean_string('monthly_payment_currency') }} as monthly_payment_currency,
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
            "legacy_loan_management_loan_splitcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

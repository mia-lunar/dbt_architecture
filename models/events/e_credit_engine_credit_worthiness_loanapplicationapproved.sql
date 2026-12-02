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
    _entityid as credit_worthiness_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('application_id') }} as application_id,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('account_id') }} as account_id,
    first_payment_date as first_payment_date,
    {{ clean_string('loan_product') }} as loan_product,
    loan_amount as loan_amount,
    monthly_payment as monthly_payment,
    interest_rate as interest_rate,
    timestamp as timestamp,
    is_elevated as is_elevated,
    rejection_overridden as rejection_overridden,
    {{ clean_string('rejection_overridden_reason') }} as rejection_overridden_reason,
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
            "credit_engine_credit_worthiness_loanapplicationapproved",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

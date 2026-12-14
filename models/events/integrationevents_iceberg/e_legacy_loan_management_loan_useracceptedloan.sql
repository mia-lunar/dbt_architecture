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
    {{ clean_string('application_id') }} as application_id,
    {{ clean_string('loan_product') }} as loan_product,
    {{ clean_string('loan_category') }} as loan_category,
    {{ clean_string('loan_amount') }} as loan_amount,
    {{ clean_string('monthly_downpayment_amount') }} as monthly_downpayment_amount,
    {{ clean_string('interest_rate') }} as interest_rate,
    {{ clean_string('total_loan_with_interest_amount') }} as total_loan_with_interest_amount,
    {{ clean_string('total_cost_amount') }} as total_cost_amount,
    {{ clean_string('yearly_cost_interest') }} as yearly_cost_interest,
    loan_maturity_period as loan_maturity_period,
    first_payment_date as first_payment_date,
    loan_completed_date as loan_completed_date,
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
            "legacy_loan_management_loan_useracceptedloan",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    {{ clean_string('amount.currency') }} as amount_currency,
    amount.amount as amount_amount,
    no_go_previous_loss_or_provision as no_go_previous_loss_or_provision,
    no_go_in_rki as no_go_in_rki,
    no_go_disposable_income as no_go_disposable_income,
    no_go_death as no_go_death,
    no_go_unauthorized_or_under_guardianship as no_go_unauthorized_or_under_guardianship,
    no_go_age as no_go_age,
    no_go_eos_citizenship as no_go_eos_citizenship,
    no_go_debt_factor as no_go_debt_factor,
    no_go_address as no_go_address,
    no_go_public_debt as no_go_public_debt,
    no_go_bankrupt as no_go_bankrupt,
    no_go_risk_class as no_go_risk_class,
    no_go_credit_override as no_go_credit_override,
    no_go_warning_rejection as no_go_warning_rejection,
    no_go_credit_warning as no_go_credit_warning,
    no_go_expenses_debt_collection as no_go_expenses_debt_collection,
    no_go_fortune as no_go_fortune,
    processed_at as processed_at,
    event_timestamp as event_timestamp,
    credit_score as credit_score,
    credit_score_applicant_age as credit_score_applicant_age,
    credit_score_total_debt_burden as credit_score_total_debt_burden,
    credit_score_residential_status as credit_score_residential_status,
    credit_score_salary_account as credit_score_salary_account,
    credit_score_location as credit_score_location,
    credit_score_time_on_books as credit_score_time_on_books,
    credit_score_marital_status as credit_score_marital_status,
    credit_score_employment_type as credit_score_employment_type,
    credit_score_number_of_children as credit_score_number_of_children,
    credit_score_nationality as credit_score_nationality,
    disposable_income as disposable_income,
    {{ clean_string('risk_class') }} as risk_class,
    depreciation_rate as depreciation_rate,
    interest_rate as interest_rate,
    apr as apr,
    terms_per_year as terms_per_year,
    debt_factor as debt_factor,
    {{ clean_string('cause') }} as cause,
    timestamp as timestamp,
    is_elevated as is_elevated,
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
            "credit_engine_credit_worthiness_level3applicationprocessed",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

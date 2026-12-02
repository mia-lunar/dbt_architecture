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
    loan_amount as loan_amount,
    credit_score as credit_score,
    behaviour_score as behaviour_score,
    disposable_income as disposable_income,
    {{ clean_string('risk_class') }} as risk_class,
    interest_rate as interest_rate,
    debt_factor as debt_factor,
    no_go_age as no_go_age,
    no_go_disposable as no_go_disposable,
    no_go_debt_factor as no_go_debt_factor,
    no_go_address as no_go_address,
    no_go_public_debt as no_go_public_debt,
    no_go_previous_loss_or_provision as no_go_previous_loss_or_provision,
    no_go_bankrupt as no_go_bankrupt,
    no_go_death as no_go_death,
    no_go_unauthorized_or_under_guardianship as no_go_unauthorized_or_under_guardianship,
    no_go_in_rki as no_go_in_rki,
    no_go_expenses_debt_collection as no_go_expenses_debt_collection,
    no_go_risk_class as no_go_risk_class,
    no_go_credit_override as no_go_credit_override,
    no_go_eea_citizenship as no_go_eea_citizenship,
    no_go_warning_rejection as no_go_warning_rejection,
    no_go_credit_warning as no_go_credit_warning,
    no_go_fortune as no_go_fortune,
    no_go_gambling as no_go_gambling,
    timestamp as timestamp,
    is_elevated as is_elevated,
    has_liability as has_liability,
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
            "credit_engine_credit_worthiness_creditevaluationprocessed",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

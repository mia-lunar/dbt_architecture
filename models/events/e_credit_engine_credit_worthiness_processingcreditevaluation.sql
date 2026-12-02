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
    category_car as category_car,
    category_child as category_child,
    category_down_payment as category_down_payment,
    category_other as category_other,
    category_pay_later as category_pay_later,
    category_renovation as category_renovation,
    category_self_indulgence as category_self_indulgence,
    category_study as category_study,
    category_unforseen_expense as category_unforseen_expense,
    danish_address as danish_address,
    dead as dead,
    eea_citizen as eea_citizen,
    {{ clean_string('housing_type') }} as housing_type,
    in_rki as in_rki,
    occupation_self_employed as occupation_self_employed,
    occupation_student as occupation_student,
    occupation_unemployed as occupation_unemployed,
    occupation_worker as occupation_worker,
    occupation_retired as occupation_retired,
    previous_loss as previous_loss,
    public_debt as public_debt,
    reg_h as reg_h,
    reg_midt as reg_midt,
    reg_nord as reg_nord,
    reg_other as reg_other,
    reg_sj as reg_sj,
    reg_syd as reg_syd,
    {{ clean_string('request_id') }} as request_id,
    under_bankruptcy as under_bankruptcy,
    under_guardianship as under_guardianship,
    age as age,
    number_of_children as number_of_children,
    salary_account as salary_account,
    time_on_books as time_on_books,
    {{ clean_string('application_id') }} as application_id,
    {{ clean_string('user_id') }} as user_id,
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
            "credit_engine_credit_worthiness_processingcreditevaluation",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

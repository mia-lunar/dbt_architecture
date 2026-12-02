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
    processed_at as processed_at,
    event_timestamp as event_timestamp,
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
            "credit_engine_credit_worthiness_level2applicationprocessed",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

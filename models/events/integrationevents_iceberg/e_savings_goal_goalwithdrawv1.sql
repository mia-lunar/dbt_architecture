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
    _entityid as goal_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('id') }} as payload_id,
    created as created_at,
    updated as updated_at,
    {{ clean_string('user_id') }} as user_id,
    -- {{ clean_string('goal_id') }} as goal_id,
    {{ clean_string('amount.currency') }} as amount_currency,
    {{ clean_string('amount.amount') }} as amount_amount,
    {{ clean_string('"type"') }} as "type",
    {{ clean_string('account.account_id') }} as account_account_id,
    {{ clean_string('account.account_type') }} as account_account_type,
    {{ clean_string('goal_balance_after.currency') }} as goal_balance_after_currency,
    {{ clean_string('goal_balance_after.amount') }} as goal_balance_after_amount,
    {{ clean_string('account_goal_balance_after.currency') }} as account_goal_balance_after_currency,
    {{ clean_string('account_goal_balance_after.amount') }} as account_goal_balance_after_amount,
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
            "savings_goal_goalwithdrawv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    {{ clean_string('"type"') }} as "type",
    -- {{ clean_string('goal.id') }} as goal_id,
    {{ clean_string('goal.template_id') }} as goal_template_id,
    {{ clean_string('goal.template_internal_name') }} as goal_template_internal_name,
    {{ clean_string('goal.user_id') }} as goal_user_id,
    {{ clean_string('goal.title') }} as goal_title,
    {{ clean_string('goal.target.currency') }} as goal_target_currency,
    {{ clean_string('goal.target.amount') }} as goal_target_amount,
    goal.created as goal_created,
    goal.updated as goal_updated,
    goal.deleted as goal_deleted,
    goal.achieved as goal_achieved,
    goal.cashed_out as goal_cashed_out,
    goal.read_only as goal_read_only,
    {{ clean_string('goal.balance.currency') }} as goal_balance_currency,
    {{ clean_string('goal.balance.amount') }} as goal_balance_amount,
    goal.fields as goal_fields,  -- array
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
            "savings_goal_goalcashedoutv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as rulehit_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('hit.id') }} as hit_id,
    hit.received_at as hit_received_at,
    {{ clean_string('hit.rule_definition_id') }} as hit_rule_definition_id,
    hit.rule_version as hit_rule_version,
    {{ clean_string('hit.hit_version_status') }} as hit_hit_version_status,
    {{ clean_string('hit.data.user_id') }} as hit_data_user_id,
    {{ clean_string('hit.data.account_id') }} as hit_data_account_id,
    {{ clean_string('hit.data.payment_id') }} as hit_data_payment_id,
    hit.data.transaction_ids as hit_data_transaction_ids,  -- array
    hit.rule_definition_group_ids as hit_rule_definition_group_ids,  -- array
    {{ clean_string('evaluation') }} as evaluation,
    {{ clean_string('description') }} as description,
    {{ clean_string('evaluated_by') }} as evaluated_by,
    {{ clean_string('report_id') }} as report_id,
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
            "ruleorchestrator_rulehit_evaluatedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

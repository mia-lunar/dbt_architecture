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
    _entityid as aml_report_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('go_aml_id') }} as go_aml_id,
    created_at as created_at,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('alternate_user_ref') }} as alternate_user_ref,
    {{ clean_string('"type"') }} as "type",
    {{ clean_string('reporting_person.first_name') }} as reporting_person_first_name,
    {{ clean_string('reporting_person.last_name') }} as reporting_person_last_name,
    {{ clean_string('reporting_person.email') }} as reporting_person_email,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('action') }} as action,
    transactions as transactions,  -- array
    is_migration as is_migration,
    lunar_block as lunar_block,
    indicators as indicators,  -- array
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
            "aml_report_aml_report_createdv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

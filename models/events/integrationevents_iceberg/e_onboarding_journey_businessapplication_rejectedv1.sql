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
    _entityid as businessapplication_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('application.subject.id') }} as application_subject_id,
    {{ clean_string('application.subject."type"') }} as application_subject_type,
    {{ clean_string('application.subject.country_code') }} as application_subject_country_code,
    {{ clean_string('application.application_type."type"') }} as application_application_type_type,
    {{ clean_string('application.application_type.country_code') }} as application_application_type_country_code,
    {{ clean_string('application.case_id') }} as application_case_id,
    {{ clean_string('application.flow_id') }} as application_flow_id,
    {{ clean_string('actor.id') }} as actor_id,
    {{ clean_string('actor."type"') }} as actor_type,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('message') }} as message,
    {{ clean_string('organisation_subject.id') }} as organisation_subject_id,
    {{ clean_string('organisation_subject."type"') }} as organisation_subject_type,
    {{ clean_string('organisation_subject.country_code') }} as organisation_subject_country_code,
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
            "onboarding_journey_businessapplication_rejectedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

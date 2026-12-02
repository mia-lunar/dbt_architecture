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
    _entityid as screening_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('screening.account_owner_id') }} as screening_account_owner_id,
    {{ clean_string('screening.transfer_id') }} as screening_transfer_id,
    {{ clean_string('screening.screening_type') }} as screening_screening_type,
    {{ clean_string('screening.origin.domain') }} as screening_origin_domain,
    {{ clean_string('screening.origin.entity_type') }} as screening_origin_entity_type,
    {{ clean_string('screening.origin.entity_id') }} as screening_origin_entity_id,
    {{ clean_string('user_email') }} as user_email,
    {{ clean_string('reason') }} as reason,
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
            "counterparty_screening_screening_confirmationassessmentaddedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

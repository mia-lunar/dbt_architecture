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
    _entityid as virtual_account_number_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('virtual_account_number') }} as virtual_account_number,
    {{ clean_string('account_identification_id') }} as account_identification_id,
    {{ clean_string('legal_entity_id') }} as legal_entity_id,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('partner_id') }} as partner_id,
    {{ clean_string('entity_id') }} as entity_id,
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
            "banking_services_virtual_account_number_activatedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

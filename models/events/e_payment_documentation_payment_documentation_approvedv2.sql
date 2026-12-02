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
    _entityid as payment_documentation_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('payment_documentation.user_id') }} as payment_documentation_user_id,
    {{ clean_string('payment_documentation.purpose') }} as payment_documentation_purpose,
    {{ clean_string('payment_documentation.payment_type') }} as payment_documentation_payment_type,
    payment_documentation.documents as payment_documentation_documents,  -- array
    {{ clean_string('payment_documentation.approval_level') }} as payment_documentation_approval_level,
    {{ clean_string('performed_by') }} as performed_by,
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
            "payment_documentation_payment_documentation_approvedv2",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

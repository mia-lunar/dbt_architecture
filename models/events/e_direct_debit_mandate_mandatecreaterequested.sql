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
    _entityid as mandate_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('userid') }} as userid,
    {{ clean_string('mandateid') }} as mandateid,
    happenedat as happenedat,
    {{ clean_string('accountid') }} as accountid,
    {{ clean_string('customernumber') }} as customernumber,
    {{ clean_string('pbsnumber') }} as pbsnumber,
    {{ clean_string('debtorgroupnumber') }} as debtorgroupnumber,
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
            "direct_debit_mandate_mandatecreaterequested",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

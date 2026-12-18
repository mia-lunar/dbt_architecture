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
    {{ clean_string('userid') }} as user_id,
    -- {{ clean_string('mandateid') }} as mandate_id,  -- hashed out: derived from _entityid (see mandate_id above)
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('accountid') }} as account_id,
    {{ clean_string('customernumber') }} as customer_number,
    {{ clean_string('pbsnumber') }} as pbs_number,
    {{ clean_string('debtorgroupnumber') }} as debtor_group_number,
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

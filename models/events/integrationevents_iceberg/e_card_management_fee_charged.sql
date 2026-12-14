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
    _entityid as fee_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('title') }} as title,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('fee_type') }} as fee_type,
    {{ clean_string('transaction_title') }} as transaction_title,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('currency') }} as currency,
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
            "card_management_fee_charged",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    {{ clean_string('feetransferid') }} as fee_transfer_id,
    {{ clean_string('fromaccountid') }} as from_account_id,
    {{ clean_string('originaltransferid') }} as original_transfer_id,
    originalpostingtime as original_posting_time,
    {{ clean_string('amount.Currency') }} as amount_currency,
    {{ clean_string('amount."Value"') }} as amount_value,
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
            "international_transfer_fee_posted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as transfer_fee_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('origintransactionid') }} as origin_transaction_id,
    amount as amount,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('senderaccountid') }} as sender_account_id,
    {{ clean_string('feetransactionid') }} as fee_transaction_id,
    {{ clean_string('userid') }} as user_id,
    postedtime as posted_time,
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
            "transfer_fee_transfer_fee_transferfeefeecollected",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

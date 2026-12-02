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
    _entityid as quote_id,
    _domain,
    _entitytype,
    _eventname,
    happened_at as payload_happened_at,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('bundle_id') }} as bundle_id,
    {{ clean_string('bank_account_id') }} as bank_account_id,
    {{ clean_string('account_currency') }} as account_currency,
    {{ clean_string('quote_currency') }} as quote_currency,
    {{ clean_string('fx_rate') }} as fx_rate,
    quotes as quotes,  -- array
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
            "crypto_management_quote_quoteinitiated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

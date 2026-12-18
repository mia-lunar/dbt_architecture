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
    _entityid as payout_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('groupid') }} as group_id,
    {{ clean_string('transactionid') }} as transaction_id,
    {{ clean_string('fromuserid') }} as from_user_id,
    {{ clean_string('touserid') }} as to_user_id,
    amount as amount,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('receiverbban') }} as receiver_bban,
    {{ clean_string('receiverlunaraccountid') }} as receiver_lunar_account_id,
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
            "share_it_payout_settlementcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

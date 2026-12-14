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
    _entityid as group_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('expenseid') }} as expense_id,
    -- {{ clean_string('groupid') }} as group_id,  -- hashed out: derived from _entityid (see group_id above)
    {{ clean_string('addedbyuserid') }} as added_by_user_id,
    {{ clean_string('paidbyuserid') }} as paid_by_user_id,
    {{ clean_string('description') }} as description,
    amount as amount,
    {{ clean_string('currency') }} as currency,
    transactionamount as transaction_amount,
    {{ clean_string('transactioncurrency') }} as transaction_currency,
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
            "share_it_group_groupexpensecreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

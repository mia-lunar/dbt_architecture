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
    _entityid as topup_id,
    _domain,
    _entitytype,
    _eventname,
    happenedat as happenedat,
    {{ clean_string('userid') }} as userid,
    {{ clean_string('topupid') }} as topupid,
    {{ clean_string('topuptype') }} as topuptype,
    {{ clean_string('topupsourceid') }} as topupsourceid,
    {{ clean_string('bankaccountid') }} as bankaccountid,
    topupamount.amount as topupamount_amount,
    {{ clean_string('topupamount.currency') }} as topupamount_currency,
    feeamount.amount as feeamount_amount,
    {{ clean_string('feeamount.currency') }} as feeamount_currency,
    paylikefeeamount.amount as paylikefeeamount_amount,
    {{ clean_string('paylikefeeamount.currency') }} as paylikefeeamount_currency,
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
            "add_money_topup_topupcompleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

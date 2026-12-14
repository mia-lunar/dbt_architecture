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
    _entityid as payment_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('subscriptionid') }} as subscription_id,
    {{ clean_string('transactionid') }} as transaction_id,
    {{ clean_string('userid') }} as user_id,
    amount.amount as amount_amount,
    {{ clean_string('amount.currency') }} as amount_currency,
    {{ clean_string('"date"') }} as "date",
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
            "subaio_payment_paymentcreated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

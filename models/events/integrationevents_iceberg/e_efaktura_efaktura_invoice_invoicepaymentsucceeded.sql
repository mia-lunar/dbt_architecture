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
    _entityid as efaktura_invoice_id,
    _domain,
    _entitytype,
    _eventname,
    -- happenedat as happenedat,  -- commented out: hashed out because happened_at is derived from _timestamp
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('invoiceid') }} as invoice_id,
    {{ clean_string('issuerid') }} as issuer_id,
    {{ clean_string('paymentid') }} as payment_id,
    {{ clean_string('transactionid') }} as transaction_id,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('paymentamount') }} as payment_amount,
    {{ clean_string('accountid') }} as account_id,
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
            "efaktura_efaktura_invoice_invoicepaymentsucceeded",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

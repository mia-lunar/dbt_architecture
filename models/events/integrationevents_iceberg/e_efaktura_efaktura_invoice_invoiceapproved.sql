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
    happenedat as happenedat,
    {{ clean_string('userid') }} as userid,
    {{ clean_string('invoiceid') }} as invoiceid,
    {{ clean_string('issuerid') }} as issuerid,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('approvedpaymentamount') }} as approvedpaymentamount,
    approvedpaymentdate as approvedpaymentdate,
    {{ clean_string('originalpaymentamount') }} as originalpaymentamount,
    duedate as duedate,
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
            "efaktura_efaktura_invoice_invoiceapproved",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as outgoing_credit_transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('paymentid') }} as payment_id,
    {{ clean_string('initiatingactor.ActorID') }} as initiatingactor_actorid,
    {{ clean_string('initiatingactor.ActorType') }} as initiatingactor_actortype,
    {{ clean_string('initiatingactor.Description') }} as initiatingactor_description,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('receiveraccountid') }} as receiver_account_id,
    {{ clean_string('receiveraccountownerid') }} as receiver_account_owner_id,
    {{ clean_string('receivertitle') }} as receiver_title,
    longdescription as long_description, -- array
    {{ clean_string('paymentorigin') }} as payment_origin,
    {{ clean_string('paymentoriginid') }} as payment_origin_id,
    {{ clean_string('receivertransactionid') }} as receiver_transaction_id,
    {{ clean_string('transfertype') }} as transfer_type,
    immediate as immediate,
    {{ clean_string('paymentdate') }} as payment_date,
    {{ clean_string('internalsenderinfo.SenderAccountID') }} as internalsenderinfo_senderaccountid,
    {{ clean_string('internalsenderinfo.SenderAccountCountryCode') }} as internalsenderinfo_senderaccountcountrycode,
    {{ clean_string('internalsenderinfo.SenderAccountOwnerUserID') }} as internalsenderinfo_senderaccountowneruserid,
    {{ clean_string('internalsenderinfo.SenderTransactionID') }} as internalsenderinfo_sendertransactionid,
    {{ clean_string('internalsenderinfo.PaymentOrigin') }} as internalsenderinfo_paymentorigin,
    {{ clean_string('internalsenderinfo.PaymentOriginID') }} as internalsenderinfo_paymentoriginid,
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
            "account_payments_outgoing_credit_transfer_incomingcredittransfertransactionposted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

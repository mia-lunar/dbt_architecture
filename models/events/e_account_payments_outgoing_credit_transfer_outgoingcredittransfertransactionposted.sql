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
    {{ clean_string('paymentid') }} as paymentid,
    {{ clean_string('initiatingactor.ActorID') }} as initiatingactor_actorid,
    {{ clean_string('initiatingactor.ActorType') }} as initiatingactor_actortype,
    {{ clean_string('initiatingactor.Description') }} as initiatingactor_description,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('currency') }} as currency,
    {{ clean_string('senderaccountid') }} as senderaccountid,
    {{ clean_string('senderaccountcountrycode') }} as senderaccountcountrycode,
    {{ clean_string('senderaccountowneruserid') }} as senderaccountowneruserid,
    {{ clean_string('receiverbban') }} as receiverbban,
    {{ clean_string('sendertitle') }} as sendertitle,
    {{ clean_string('receivertitle') }} as receivertitle,
    longdescription as longdescription,  -- array
    {{ clean_string('paymentorigin') }} as paymentorigin,
    {{ clean_string('paymentoriginid') }} as paymentoriginid,
    {{ clean_string('senderreservationid') }} as senderreservationid,
    {{ clean_string('sendertransactionid') }} as sendertransactionid,
    {{ clean_string('transfertype') }} as transfertype,
    immediate as immediate,
    {{ clean_string('paymentdate') }} as paymentdate,
    {{ clean_string('internalreceiverinfo.ReceiverAccountID') }} as internalreceiverinfo_receiveraccountid,
    {{ clean_string('internalreceiverinfo.ReceiverAccountCountryCode') }} as internalreceiverinfo_receiveraccountcountrycode,
    {{ clean_string('internalreceiverinfo.ReceiverAccountOwnerID') }} as internalreceiverinfo_receiveraccountownerid,
    {{ clean_string('internalreceiverinfo.ReceiverTransactionID') }} as internalreceiverinfo_receivertransactionid,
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
            "account_payments_outgoing_credit_transfer_outgoingcredittransfertransactionposted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

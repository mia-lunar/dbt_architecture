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
    {{ clean_string('senderaccountid') }} as sender_account_id,
    {{ clean_string('senderaccountcountrycode') }} as sender_account_country_code,
    {{ clean_string('senderaccountowneruserid') }} as sender_account_owner_user_id,
    {{ clean_string('receiverbban') }} as receiver_bban,
    {{ clean_string('sendertitle') }} as sender_title,
    {{ clean_string('receivertitle') }} as receiver_title,
    longdescription as long_description, -- array
    {{ clean_string('paymentorigin') }} as payment_origin,
    {{ clean_string('paymentoriginid') }} as payment_origin_id,
    {{ clean_string('senderreservationid') }} as sender_reservation_id,
    {{ clean_string('sendertransactionid') }} as sender_transaction_id,
    {{ clean_string('transfertype') }} as transfer_type,
    immediate as immediate,
    {{ clean_string('paymentdate') }} as payment_date,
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

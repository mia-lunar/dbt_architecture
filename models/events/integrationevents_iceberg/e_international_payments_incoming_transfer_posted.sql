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
    _entityid as incoming_transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transferid') }} as transfer_id,
    {{ clean_string('receiver.IBAN') }} as receiver_iban,
    {{ clean_string('receiver.BBAN') }} as receiver_bban,
    {{ clean_string('receiver.BIC') }} as receiver_bic,
    {{ clean_string('sender."Name"') }} as sender_name,
    {{ clean_string('sender.Address') }} as sender_address,
    {{ clean_string('sender.IBAN') }} as sender_iban,
    {{ clean_string('sender.BBAN') }} as sender_bban,
    {{ clean_string('sender.BIC') }} as sender_bic,
    {{ clean_string('message') }} as message,
    {{ clean_string('transferamount.Currency') }} as transferamount_currency,
    {{ clean_string('transferamount."Value"') }} as transferamount_value,
    {{ clean_string('transfertype') }} as transfer_type,
    {{ clean_string('vaulttransferids.Settlement') }} as vaulttransferids_settlement,
    {{ clean_string('vaulttransferids.FxBuy') }} as vaulttransferids_fxbuy,
    {{ clean_string('vaulttransferids.FxSell') }} as vaulttransferids_fxsell,
    {{ clean_string('vaulttransferids.Fee') }} as vaulttransferids_fee,
    {{ clean_string('receiveraccountid') }} as receiver_account_id,
    {{ clean_string('feeaccountid') }} as fee_account_id,
    {{ clean_string('postedamount.Currency') }} as postedamount_currency,
    {{ clean_string('postedamount."Value"') }} as postedamount_value,
    {{ clean_string('fxfeeamount.Currency') }} as fxfeeamount_currency,
    {{ clean_string('fxfeeamount."Value"') }} as fxfeeamount_value,
    {{ clean_string('processingfeeamount.Currency') }} as processingfeeamount_currency,
    {{ clean_string('processingfeeamount."Value"') }} as processingfeeamount_value,
    {{ clean_string('conversionrate') }} as conversion_rate,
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
            "international_payments_incoming_transfer_posted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

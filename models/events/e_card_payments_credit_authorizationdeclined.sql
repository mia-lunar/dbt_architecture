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
    _entityid as credit_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('creditid') }} as creditid,
    {{ clean_string('cardid') }} as cardid,
    {{ clean_string('cardscheme') }} as cardscheme,
    {{ clean_string('accountid') }} as accountid,
    {{ clean_string('issuerprocessor') }} as issuerprocessor,
    {{ clean_string('merchant.id') }} as merchant_id,
    {{ clean_string('merchant."name"') }} as merchant_name,
    {{ clean_string('merchant.city') }} as merchant_city,
    {{ clean_string('merchant.country') }} as merchant_country,
    {{ clean_string('merchant.categoryCode') }} as merchant_categorycode,
    {{ clean_string('acquirerbin') }} as acquirerbin,
    {{ clean_string('businessapplicationidentifier') }} as businessapplicationidentifier,
    {{ clean_string('postingid') }} as postingid,
    {{ clean_string('credittype') }} as credittype,
    authorizationamount."value" as authorizationamount_value,
    {{ clean_string('authorizationamount.currency') }} as authorizationamount_currency,
    transactionamount."value" as transactionamount_value,
    {{ clean_string('transactionamount.currency') }} as transactionamount_currency,
    conversionrate as conversionrate,
    estimatedfees."value" as estimatedfees_value,
    {{ clean_string('estimatedfees.currency') }} as estimatedfees_currency,
    {{ clean_string('schemereference') }} as schemereference,
    {{ clean_string('entrymode.panMode') }} as entrymode_panmode,
    {{ clean_string('entrymode.pinMode') }} as entrymode_pinmode,
    {{ clean_string('reason') }} as reason,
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
            "card_payments_credit_authorizationdeclined",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    -- {{ clean_string('creditid') }} as credit_id,  -- hashed out: derived from _entityid (see credit_id above)
    {{ clean_string('cardid') }} as card_id,
    {{ clean_string('cardscheme') }} as card_scheme,
    {{ clean_string('accountid') }} as account_id,
    {{ clean_string('issuerprocessor') }} as issuer_processor,
    {{ clean_string('merchant.id') }} as merchant_id,
    {{ clean_string('merchant."name"') }} as merchant_name,
    {{ clean_string('merchant.city') }} as merchant_city,
    {{ clean_string('merchant.country') }} as merchant_country,
    {{ clean_string('merchant.categoryCode') }} as merchant_categorycode,
    {{ clean_string('acquirerbin') }} as acquirer_bin,
    {{ clean_string('businessapplicationidentifier') }} as business_application_identifier,
    {{ clean_string('postingid') }} as posting_id,
    {{ clean_string('credittype') }} as credit_type,
    {{ clean_string('authorizationtime') }} as authorization_time,
    authorizedamount."value" as authorizedamount_value,
    {{ clean_string('authorizedamount.currency') }} as authorizedamount_currency,
    transactionamount."value" as transactionamount_value,
    {{ clean_string('transactionamount.currency') }} as transactionamount_currency,
    conversionrate as conversion_rate,
    estimatedfees."value" as estimatedfees_value,
    {{ clean_string('estimatedfees.currency') }} as estimatedfees_currency,
    {{ clean_string('schemereference') }} as scheme_reference,
    {{ clean_string('entrymode.panMode') }} as entrymode_panmode,
    {{ clean_string('entrymode.pinMode') }} as entrymode_pinmode,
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
            "card_payments_credit_authorized",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

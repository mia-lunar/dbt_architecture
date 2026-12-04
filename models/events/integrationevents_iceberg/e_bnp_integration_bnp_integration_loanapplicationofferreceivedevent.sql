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
    _entityid as bnp_integration_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('applicationid') }} as application_id,
    {{ clean_string('userid') }} as user_id,
    offerdetails.approvedAmount as offerdetails_approvedamount,
    offerdetails.cashAmount as offerdetails_cashamount,
    offerdetails.consolidationAmount as offerdetails_consolidationamount,
    {{ clean_string('offerdetails.currency') }} as offerdetails_currency,
    offerdetails.effectiveInterestRate as offerdetails_effectiveinterestrate,
    offerdetails.nominalInterestRate as offerdetails_nominalinterestrate,
    offerdetails.paymentNumberOf as offerdetails_paymentnumberof,
    offerdetails.fixedMonthlyPayment as offerdetails_fixedmonthlypayment,
    offerdetails.setupFee as offerdetails_setupfee,
    offerdetails.installmentFee as offerdetails_installmentfee,
    timestamp as timestamp,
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
            "bnp_integration_bnp_integration_loanapplicationofferreceivedevent",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

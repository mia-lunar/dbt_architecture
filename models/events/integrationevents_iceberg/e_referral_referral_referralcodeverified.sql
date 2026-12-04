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
    _entityid as referral_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('redeemerid') }} as redeemer_id,
    {{ clean_string('referrerid') }} as referrer_id,
    {{ clean_string('campaigncode') }} as campaign_code,
    verifiedat as verified_at,
    payoutamount.amount as payoutamount_amount,
    {{ clean_string('payoutamount.currency') }} as payoutamount_currency,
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
            "referral_referral_referralcodeverified",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

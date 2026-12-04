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
    _entityid as market_order_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('happened_at') }} as payload_happened_at,
    {{ clean_string('user_id') }} as user_id,
    {{ clean_string('order_id') }} as order_id,
    {{ clean_string('order_system') }} as order_system,
    {{ clean_string('broker_order_id') }} as broker_order_id,
    {{ clean_string('broker_quote_id') }} as broker_quote_id,
    {{ clean_string('coin_id') }} as coin_id,
    {{ clean_string('coin_amount') }} as coin_amount,
    {{ clean_string('coin_unit_price.amount') }} as coin_unit_price_amount,
    {{ clean_string('coin_unit_price.currency') }} as coin_unit_price_currency,
    {{ clean_string('cash_requested.amount') }} as cash_requested_amount,
    {{ clean_string('cash_requested.currency') }} as cash_requested_currency,
    {{ clean_string('fiat_without_fees_in_user_currency.amount') }} as fiat_without_fees_in_user_currency_amount,
    {{ clean_string('fiat_without_fees_in_user_currency.currency') }} as fiat_without_fees_in_user_currency_currency,
    {{ clean_string('fiat_with_fees_in_user_currency.amount') }} as fiat_with_fees_in_user_currency_amount,
    {{ clean_string('fiat_with_fees_in_user_currency.currency') }} as fiat_with_fees_in_user_currency_currency,
    {{ clean_string('exchange_rate') }} as exchange_rate,
    {{ clean_string('fee.amount') }} as fee_amount,
    {{ clean_string('fee.currency') }} as fee_currency,
    {{ clean_string('fee_percentage') }} as fee_percentage,
    {{ clean_string('bank_account_id') }} as bank_account_id,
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
            "crypto_management_market_order_marketbuyordercompleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

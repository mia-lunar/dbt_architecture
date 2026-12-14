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
    _entityid as currency_exchange_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('id') }} as payload_id,
    {{ clean_string('external_id') }} as external_id,
    {{ clean_string('organization_id') }} as organization_id,
    {{ clean_string('amount') }} as amount,
    {{ clean_string('fixed_side') }} as fixed_side,
    {{ clean_string('source_account_transfer.account_id') }} as source_account_transfer_account_id,
    {{ clean_string('source_account_transfer.account_number') }} as source_account_transfer_account_number,
    {{ clean_string('source_account_transfer.currency') }} as source_account_transfer_currency,
    {{ clean_string('source_account_transfer.amount') }} as source_account_transfer_amount,
    {{ clean_string('source_account_transfer.transfer_id') }} as source_account_transfer_transfer_id,
    {{ clean_string('target_account_transfer.account_id') }} as target_account_transfer_account_id,
    {{ clean_string('target_account_transfer.account_number') }} as target_account_transfer_account_number,
    {{ clean_string('target_account_transfer.currency') }} as target_account_transfer_currency,
    {{ clean_string('target_account_transfer.amount') }} as target_account_transfer_amount,
    {{ clean_string('target_account_transfer.transfer_id') }} as target_account_transfer_transfer_id,
    {{ clean_string('rate') }} as rate,
    {{ clean_string('market_rate') }} as market_rate,
    {{ clean_string('markup_amount') }} as markup_amount,
    {{ clean_string('markup_transfer_id') }} as markup_transfer_id,
    {{ clean_string('markup_currency') }} as markup_currency,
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
            "banking_services_currency_exchange_postedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as brand_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('brand_id') }} as brand_id,
    {{ clean_string('brand_name') }} as brand_name,
    {{ clean_string('brand_icon_url') }} as brand_icon_url,
    {{ clean_string('brand_color') }} as brand_color,
    {{ clean_string('brand_category_id') }} as brand_category_id,
    {{ clean_string('brand_emoji') }} as brand_emoji,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('transaction_id') }} as transaction_id,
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
            "transaction_overview_brand_brandedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

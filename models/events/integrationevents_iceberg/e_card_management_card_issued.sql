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
    _entityid as card_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('cardholder_id') }} as cardholder_id,
    {{ clean_string('account.id') }} as account_id,
    {{ clean_string('account.accountholder_id') }} as account_accountholder_id,
    {{ clean_string('account.holder_type') }} as account_holder_type,
    {{ clean_string('external_id') }} as external_id,
    {{ clean_string('processor') }} as processor,
    {{ clean_string('"type"') }} as "type",
    {{ clean_string('design') }} as design,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('scheme') }} as scheme,
    {{ clean_string('scheme_type') }} as scheme_type,
    {{ clean_string('masked_pan') }} as masked_pan,
    expiry_date as expiry_date,
    {{ clean_string('previous_id') }} as previous_id,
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
            "card_management_card_issued",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

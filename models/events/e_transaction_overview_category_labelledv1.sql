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
    _entityid as category_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('transaction_id') }} as transaction_id,
    {{ clean_string('account_id') }} as account_id,
    {{ clean_string('default_label.user_id') }} as default_label_user_id,
    {{ clean_string('default_label.category.id') }} as default_label_category_id,
    {{ clean_string('default_label.category.icon_url') }} as default_label_category_icon_url,
    {{ clean_string('default_label.category.mask_icon_url') }} as default_label_category_mask_icon_url,
    {{ clean_string('default_label.category.color') }} as default_label_category_color,
    {{ clean_string('default_label.category.localizable_title') }} as default_label_category_localizable_title,
    {{ clean_string('default_label."group".id') }} as default_label_group_id,
    {{ clean_string('default_label."group".icon_url') }} as default_label_group_icon_url,
    {{ clean_string('default_label."group".localizable_title') }} as default_label_group_localizable_title,
    {{ clean_string('default_label.localizable_title') }} as default_label_localizable_title,
    {{ clean_string('default_label.icon_url') }} as default_label_icon_url,
    {{ clean_string('default_label.icon_background_url') }} as default_label_icon_background_url,
    {{ clean_string('default_label.badge_url') }} as default_label_badge_url,
    {{ clean_string('default_label.user_defined_category_id') }} as default_label_user_defined_category_id,
    default_label.exclude_from_spend as default_label_exclude_from_spend,
    default_label.hidden as default_label_hidden,
    {{ clean_string('default_label.billing_amount_override') }} as default_label_billing_amount_override,
    {{ clean_string('default_label.color') }} as default_label_color,
    {{ clean_string('default_label.app_reference_id') }} as default_label_app_reference_id,
    user_labels as user_labels,  -- array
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
            "transaction_overview_category_labelledv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

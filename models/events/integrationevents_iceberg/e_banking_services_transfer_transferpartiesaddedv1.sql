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
    _entityid as transfer_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('sender.private_person.first_name') }} as sender_private_person_first_name,
    sender.private_person.middle_names as sender_private_person_middle_names,  -- array
    {{ clean_string('sender.private_person.last_name') }} as sender_private_person_last_name,
    {{ clean_string('sender.private_person.date_of_birth') }} as sender_private_person_date_of_birth,
    {{ clean_string('sender.private_person.address.country') }} as sender_private_person_address_country,
    sender.private_person.address.lines as sender_private_person_address_lines,  -- array
    {{ clean_string('sender.private_person.address.city') }} as sender_private_person_address_city,
    {{ clean_string('sender.private_person.address.postal_code') }} as sender_private_person_address_postal_code,
    {{ clean_string('sender.private_person.address.state_or_province') }} as sender_private_person_address_state_or_province,
    {{ clean_string('sender.private_person.account_number') }} as sender_private_person_account_number,
    {{ clean_string('sender.business."name"') }} as sender_business_name,
    {{ clean_string('sender.business.registration_number') }} as sender_business_registration_number,
    {{ clean_string('sender.business.address.country') }} as sender_business_address_country,
    sender.business.address.lines as sender_business_address_lines,  -- array
    {{ clean_string('sender.business.address.city') }} as sender_business_address_city,
    {{ clean_string('sender.business.address.postal_code') }} as sender_business_address_postal_code,
    {{ clean_string('sender.business.address.state_or_province') }} as sender_business_address_state_or_province,
    {{ clean_string('sender.business.registration_date') }} as sender_business_registration_date,
    {{ clean_string('sender.business.account_number') }} as sender_business_account_number,
    {{ clean_string('receiver.private_person.first_name') }} as receiver_private_person_first_name,
    receiver.private_person.middle_names as receiver_private_person_middle_names,  -- array
    {{ clean_string('receiver.private_person.last_name') }} as receiver_private_person_last_name,
    {{ clean_string('receiver.private_person.date_of_birth') }} as receiver_private_person_date_of_birth,
    {{ clean_string('receiver.private_person.address.country') }} as receiver_private_person_address_country,
    receiver.private_person.address.lines as receiver_private_person_address_lines,  -- array
    {{ clean_string('receiver.private_person.address.city') }} as receiver_private_person_address_city,
    {{ clean_string('receiver.private_person.address.postal_code') }} as receiver_private_person_address_postal_code,
    {{ clean_string('receiver.private_person.address.state_or_province') }} as receiver_private_person_address_state_or_province,
    {{ clean_string('receiver.private_person.account_number') }} as receiver_private_person_account_number,
    {{ clean_string('receiver.business."name"') }} as receiver_business_name,
    {{ clean_string('receiver.business.registration_number') }} as receiver_business_registration_number,
    {{ clean_string('receiver.business.address.country') }} as receiver_business_address_country,
    receiver.business.address.lines as receiver_business_address_lines,  -- array
    {{ clean_string('receiver.business.address.city') }} as receiver_business_address_city,
    {{ clean_string('receiver.business.address.postal_code') }} as receiver_business_address_postal_code,
    {{ clean_string('receiver.business.address.state_or_province') }} as receiver_business_address_state_or_province,
    {{ clean_string('receiver.business.registration_date') }} as receiver_business_registration_date,
    {{ clean_string('receiver.business.account_number') }} as receiver_business_account_number,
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
            "banking_services_transfer_transferpartiesaddedv1",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

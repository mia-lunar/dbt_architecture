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
    _entityid as organisation_onboarding_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('organisationparty.OrganisationPartyId') }} as organisationparty_organisationpartyid,
    {{ clean_string('organisationparty.IdentityId') }} as organisationparty_identityid,
    {{ clean_string('organisationparty.Role') }} as organisationparty_role,
    {{ clean_string('organisationid') }} as organisation_id,
    {{ clean_string('countrycode') }} as country_code,
    {{ clean_string('initiationtype') }} as initiation_type,
    {{ clean_string('rejectedby') }} as rejected_by,
    {{ clean_string('message') }} as message,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('internalreason') }} as internal_reason,
    {{ clean_string('internalmessage') }} as internal_message,
    {{ clean_string('flowid') }} as flow_id,
    {{ clean_string('flowtype') }} as flow_type,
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
            "onboarding_events_organisation_onboarding_organisationonboardingrejectevent",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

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
    _entityid as onboarding_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('invitedby.ID') }} as invitedby_id,
    {{ clean_string('invitedby."Type"') }} as invitedby_type,
    {{ clean_string('invitedby.Email') }} as invitedby_email,
    {{ clean_string('invitationid') }} as invitation_id,
    {{ clean_string('identityid') }} as identity_id,
    {{ clean_string('membertype') }} as member_type,
    {{ clean_string('organisationpartyid') }} as organisation_party_id,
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
            "business_team_onboarding_onboardingcompleted",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

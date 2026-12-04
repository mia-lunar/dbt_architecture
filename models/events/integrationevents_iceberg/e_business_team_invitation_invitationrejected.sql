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
    _entityid as invitation_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('reason') }} as reason,
    {{ clean_string('rejectedby.ID') }} as rejectedby_id,
    {{ clean_string('rejectedby."Type"') }} as rejectedby_type,
    {{ clean_string('rejectedby.Email') }} as rejectedby_email,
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
            "business_team_invitation_invitationrejected",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

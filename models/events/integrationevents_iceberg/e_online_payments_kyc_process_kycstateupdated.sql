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
    _entityid as kyc_process_id,
    _domain,
    _entitytype,
    _eventname,
    -- {{ clean_string('kycprocessid') }} as kyc_process_id,  -- hashed out: derived from _entityid (see kyc_process_id above)
    {{ clean_string('state.ProcessStartedTime') }} as state_processstartedtime,
    {{ clean_string('state.SubmittedTime') }} as state_submittedtime,
    {{ clean_string('state.PaylikeApplicationCreatedTime') }} as state_paylikeapplicationcreatedtime,
    {{ clean_string('state.PaylikeApplicationUpdatedTime') }} as state_paylikeapplicationupdatedtime,
    {{ clean_string('state.ExternalApplicationState') }} as state_externalapplicationstate,
    state.AlertState.CanCapture as state_alertstate_cancapture,
    state.AlertState.CanAuthorize as state_alertstate_canauthorize,
    {{ clean_string('state.AlertState.Alert') }} as state_alertstate_alert,
    state.ActionRequiredState.Web as state_actionrequiredstate_web,
    state.ActionRequiredState.Manual as state_actionrequiredstate_manual,
    state.ActionRequiredState.ChangesRequested as state_actionrequiredstate_changesrequested,  -- array
    {{ clean_string('state.UserKeyState') }} as state_userkeystate,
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
            "online_payments_kyc_process_kycstateupdated",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

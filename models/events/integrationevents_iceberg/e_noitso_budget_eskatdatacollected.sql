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
    _entityid as budget_id,
    _domain,
    _entitytype,
    _eventname,
    {{ clean_string('userid') }} as user_id,
    {{ clean_string('referenceid') }} as reference_id,
    derivedeskat.AnnualCalculatedTax as derivedeskat_annualcalculatedtax,
    derivedeskat.Assets as derivedeskat_assets,
    derivedeskat.CoincidingSalarySlipRegistrationsCount as derivedeskat_coincidingsalaryslipregistrationscount,
    derivedeskat.Debt as derivedeskat_debt,
    derivedeskat.DebtFactor as derivedeskat_debtfactor,
    derivedeskat.Employers as derivedeskat_employers,  -- array
    {{ clean_string('derivedeskat.ErrorWarnTax') }} as derivedeskat_errorwarntax,
    derivedeskat.Fortune as derivedeskat_fortune,
    derivedeskat.GrossPaySalarySlip as derivedeskat_grosspaysalaryslip,
    derivedeskat.HasCoincidingSalarySlipRegistrations as derivedeskat_hascoincidingsalaryslipregistrations,
    derivedeskat.HasCoincidingSalarySlipRegistrationsExceedingThreshold as derivedeskat_hascoincidingsalaryslipregistrationsexceedingthreshold,
    derivedeskat.HasNoTaxReport as derivedeskat_hasnotaxreport,
    derivedeskat.HasPermanentJob as derivedeskat_haspermanentjob,
    derivedeskat.HasPropertyOwnership as derivedeskat_haspropertyownership,
    derivedeskat.HasImproberSalarySlipRegistrationDate as derivedeskat_hasimprobersalaryslipregistrationdate,
    derivedeskat.HasNoSalarySlips as derivedeskat_hasnosalaryslips,
    derivedeskat.IsOnSocialWellfare as derivedeskat_isonsocialwellfare,
    derivedeskat.LastYearIncome as derivedeskat_lastyearincome,
    derivedeskat.PersonalIncome as derivedeskat_personalincome,
    derivedeskat.ProjectedGrossMonthlyIncome as derivedeskat_projectedgrossmonthlyincome,
    derivedeskat.ProjectedSalaryChangePct as derivedeskat_projectedsalarychangepct,
    derivedeskat.ProjectedSalaryIncreasePct as derivedeskat_projectedsalaryincreasepct,
    derivedeskat.UnsettledTax as derivedeskat_unsettledtax,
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
            "noitso_budget_eskatdatacollected",
        )
    }}
where
    1 = 1
    {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}

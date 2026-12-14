{{ config(materialized="table", schema="stage") }}

-- KYC state of an organisation: one row per organisation.
-- Grain: organisation_id
-- The organisations are taken from OrganisationCreatedV2, the same spine as s_organisation. This assumes that event
-- holds every organisation_id; the relationship tests from the KYC organisation events to it check this.
-- Only single-value KYC attributes are included. Beneficial owners, industries, KYC files, online presences,
-- skipped file categories and tax residencies are lists, and the list parts of payment options, sales outlets and
-- switching-bank reasons are lists too. Those belong in separate unnested models, which are not built yet.
-- Each attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- and <attribute>_updated_at is the time of that event.
with

    organisation_created_v2 as (
        select *
        from {{ ref("e_organisation_organisation_organisationcreatedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_business_description_updated as (
        select *
        from {{ ref("e_kyc_organisation_businessdescriptionupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_courier_goods_weight_updated as (
        select *
        from {{ ref("e_kyc_organisation_couriergoodsweightupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_fatca_crs_status_updated as (
        select *
        from {{ ref("e_kyc_organisation_fatcacrsstatusupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_incoming_transfers_updated as (
        select *
        from {{ ref("e_kyc_organisation_incominginternationaltransfersupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_intended_engagement_updated as (
        select *
        from {{ ref("e_kyc_organisation_intendedengagementupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_number_of_employees_updated as (
        select *
        from {{ ref("e_kyc_organisation_numberofemployeesupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_payment_options_updated as (
        select *
        from {{ ref("e_kyc_organisation_paymentoptionsupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_sales_outlets_updated as (
        select *
        from {{ ref("e_kyc_organisation_salesoutletsupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_why_switching_bank_reasons_updated as (
        select *
        from {{ ref("e_kyc_organisation_whyswitchingbankreasonsupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    kyc_organisation_dimension as (
        select
            organisation_created_v2.organisation_id,
            kyc_organisation_business_description_updated.business_description,
            kyc_organisation_business_description_updated.happened_at as business_description_updated_at,
            kyc_organisation_courier_goods_weight_updated.courier_goods_weight,
            kyc_organisation_courier_goods_weight_updated.happened_at as courier_goods_weight_updated_at,
            kyc_organisation_fatca_crs_status_updated.fatca_crs_status,
            kyc_organisation_fatca_crs_status_updated.happened_at as fatca_crs_status_updated_at,
            kyc_organisation_incoming_transfers_updated.expected as incoming_transfers_expected,
            kyc_organisation_incoming_transfers_updated.reason as incoming_transfers_reason,
            kyc_organisation_incoming_transfers_updated.amount_per_year as incoming_transfers_amount_per_year,
            kyc_organisation_incoming_transfers_updated.transfers_per_year as incoming_transfers_per_year,
            kyc_organisation_incoming_transfers_updated.happened_at as incoming_transfers_updated_at,
            kyc_organisation_intended_engagement_updated.intended_engagement,
            kyc_organisation_intended_engagement_updated.happened_at as intended_engagement_updated_at,
            kyc_organisation_number_of_employees_updated.number_of_employees,
            kyc_organisation_number_of_employees_updated.happened_at as number_of_employees_updated_at,
            kyc_organisation_payment_options_updated.cash_percentage as payment_options_cash_percentage,
            kyc_organisation_payment_options_updated.cash_usage_description as payment_options_cash_usage_description,
            kyc_organisation_payment_options_updated.happened_at as payment_options_updated_at,
            kyc_organisation_sales_outlets_updated.other_outlets_description as sales_outlets_other_description,
            kyc_organisation_sales_outlets_updated.happened_at as sales_outlets_updated_at,
            kyc_organisation_why_switching_bank_reasons_updated.why_switching_bank_other_reason,
            kyc_organisation_why_switching_bank_reasons_updated.happened_at as why_switching_bank_updated_at
        from organisation_created_v2
        left join kyc_organisation_business_description_updated
            on organisation_created_v2.organisation_id = kyc_organisation_business_description_updated.organisation_id
        left join kyc_organisation_courier_goods_weight_updated
            on organisation_created_v2.organisation_id = kyc_organisation_courier_goods_weight_updated.organisation_id
        left join kyc_organisation_fatca_crs_status_updated
            on organisation_created_v2.organisation_id = kyc_organisation_fatca_crs_status_updated.organisation_id
        left join kyc_organisation_incoming_transfers_updated
            on organisation_created_v2.organisation_id = kyc_organisation_incoming_transfers_updated.organisation_id
        left join kyc_organisation_intended_engagement_updated
            on organisation_created_v2.organisation_id = kyc_organisation_intended_engagement_updated.organisation_id
        left join kyc_organisation_number_of_employees_updated
            on organisation_created_v2.organisation_id = kyc_organisation_number_of_employees_updated.organisation_id
        left join kyc_organisation_payment_options_updated
            on organisation_created_v2.organisation_id = kyc_organisation_payment_options_updated.organisation_id
        left join kyc_organisation_sales_outlets_updated
            on organisation_created_v2.organisation_id = kyc_organisation_sales_outlets_updated.organisation_id
        left join kyc_organisation_why_switching_bank_reasons_updated
            on organisation_created_v2.organisation_id = kyc_organisation_why_switching_bank_reasons_updated.organisation_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            organisation_id,
            business_description,
            business_description_updated_at,
            courier_goods_weight,
            courier_goods_weight_updated_at,
            fatca_crs_status,
            fatca_crs_status_updated_at,
            incoming_transfers_expected,
            incoming_transfers_reason,
            incoming_transfers_amount_per_year,
            incoming_transfers_per_year,
            incoming_transfers_updated_at,
            intended_engagement,
            intended_engagement_updated_at,
            number_of_employees,
            number_of_employees_updated_at,
            payment_options_cash_percentage,
            payment_options_cash_usage_description,
            payment_options_updated_at,
            sales_outlets_other_description,
            sales_outlets_updated_at,
            why_switching_bank_other_reason,
            why_switching_bank_updated_at
        from kyc_organisation_dimension
    )

select *
from final

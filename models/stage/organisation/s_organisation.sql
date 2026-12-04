{{ config(materialized="table", schema="stage") }}

-- Current state of an organisation: one row per organisation.
-- Grain: organisation_id
-- The organisations are taken from OrganisationCreatedV2. This assumes V2 holds every organisation_id;
-- the relationship test from OrganisationCreated to OrganisationCreatedV2 checks this.
-- Each attribute is the latest value from its own event (row_number = 1 and most_recent_sequence),
-- except created_at, which is the first OrganisationCreated event of the organisation.
with

    organisation_created_v2 as (
        select *
        from {{ ref("e_organisation_organisation_organisationcreatedv2") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_created_v1 as (
        select *
        from {{ ref("e_organisation_organisation_organisationcreated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_type as (
        select *
        from {{ ref("e_organisation_organisation_organisationtypeupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_primary_industry_code as (
        select *
        from {{ ref("e_organisation_organisation_organisationprimaryindustrycodeupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_registration_date as (
        select *
        from {{ ref("e_organisation_organisation_organisationregistrationdateset") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_established_date as (
        select *
        from {{ ref("e_organisation_organisation_organisationestablisheddateset") }}
        where row_number = 1 and most_recent_sequence
    ),

    organisation_dimension as (
        select
            organisation_created_v2.organisation_id,
            organisation_created_v2.country_code,
            organisation_created_v2.happened_at as created_at,
            organisation_created_v1.organisation_number,
            organisation_type."type" as type,
            organisation_type.category,
            organisation_primary_industry_code.primaryindustrycode_value as primary_industry_code_value,
            organisation_primary_industry_code.primaryindustrycode_description as primary_industry_code_description,
            organisation_registration_date.registration_date,
            organisation_established_date.established_date
        from organisation_created_v2
        left join organisation_created_v1
            on organisation_created_v2.organisation_id = organisation_created_v1.organisation_id
        left join organisation_type
            on organisation_created_v2.organisation_id = organisation_type.organisation_id
        left join organisation_primary_industry_code
            on organisation_created_v2.organisation_id = organisation_primary_industry_code.organisation_id
        left join organisation_registration_date
            on organisation_created_v2.organisation_id = organisation_registration_date.organisation_id
        left join organisation_established_date
            on organisation_created_v2.organisation_id = organisation_established_date.organisation_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            organisation_id,
            organisation_number,
            country_code,
            created_at,
            type,
            category,
            primary_industry_code_value,
            primary_industry_code_description,
            registration_date,
            established_date
        from organisation_dimension
    )

select *
from final

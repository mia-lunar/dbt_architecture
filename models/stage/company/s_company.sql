{{ config(materialized="table", schema="stage") }}

-- Current state of a company: one row per company.
-- Grain: company_id
-- The companies are taken from CompanyCreated. This assumes CreatedEvent holds every company_id;
-- the relationship tests from CompanyNameUpdated and CompanyAddressUpdated to CompanyCreated check this.
-- company_number, country_code, owner_id and created_at come from CompanyCreated (owner_id is the owner at creation).
-- company_name is the latest value from CompanyNameUpdated (row_number = 1 and most_recent_sequence);
-- name_updated_at is the time of that event.
-- The address is the latest value from CompanyAddressUpdated; address_updated_at is the time of that event.
-- Owners change over time (CompanyOwnerAdded and CompanyOwnerRemoved) and are not in this model.
with

    company_created as (
        select *
        from {{ ref("e_company_company_companycreated") }}
        where row_number = 1 and most_recent_sequence
    ),

    company_name_updated as (
        select *
        from {{ ref("e_company_company_companynameupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    company_address_updated as (
        select *
        from {{ ref("e_company_company_companyaddressupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    company_dimension as (
        select
            company_created.company_id,
            company_created.company_number,
            company_created.country_code,
            company_created.owner_id,
            company_created.happened_at as created_at,
            company_name_updated.company_name,
            company_name_updated.happened_at as name_updated_at,
            company_address_updated.co_address,
            company_address_updated.street_name,
            company_address_updated.street_number,
            company_address_updated.floor,
            company_address_updated.place_name,
            company_address_updated.postal_code,
            company_address_updated.city,
            company_address_updated.country,
            company_address_updated.happened_at as address_updated_at
        from company_created
        left join company_name_updated
            on company_created.company_id = company_name_updated.company_id
        left join company_address_updated
            on company_created.company_id = company_address_updated.company_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            company_id,
            company_number,
            country_code,
            owner_id,
            created_at,
            company_name,
            name_updated_at,
            co_address,
            street_name,
            street_number,
            floor,
            place_name,
            postal_code,
            city,
            country,
            address_updated_at
        from company_dimension
    )

select *
from final

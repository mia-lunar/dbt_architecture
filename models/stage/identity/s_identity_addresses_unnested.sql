{{ config(materialized="table", schema="stage") }}

-- Current addresses of an identity: one row per identity and address.
-- Grain: id (identity_id + address_id)
-- The addresses array of the latest IdentityAddressesUpdated event is unnested into rows.
with
    identity_addresses_updated as (
        select *
        from {{ ref("e_identity_identity_identityaddressesupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    -- the array is split into a separate FROM-clause element to access its values
    -- see:
    -- https://docs.aws.amazon.com/redshift/latest/dg/tutorial-query-nested-data-sqlextensions.html
    -- the source needs an explicit alias: Redshift only unnests by navigating from an alias
    -- inner join: an identity with an empty addresses list gets no rows
    -- the keys inside each address are lowercased without underscores in the lake
    -- (addressid, addresstype, ...), so they are mapped to snake_case here
    -- street_name is left out for now: the lake stores that value under an empty key ("")
    identity_addresses as (
        select
            address_event.identity_id,
            cast(address.addressid as varchar) as address_id,
            cast(address.addresstype as varchar) as address_type,
            cast(address.addressstate as varchar) as address_state,
            cast(address.coaddress as varchar) as co_address,
            cast(address.streetnumber as varchar) as street_number,
            cast(address.floor as varchar) as floor,
            cast(address.placename as varchar) as place_name,
            cast(address.postalcode as varchar) as postal_code,
            cast(address.city as varchar) as city,
            cast(address.countrycode as varchar) as country_code,
            address_event.happened_at as address_updated_at
        from identity_addresses_updated as address_event
        inner join address_event.addresses as address on true  -- array
    ),

    identity_addresses_keyed as (
        select
            {{ generate_surrogate_key(["address_id", "address_type"]) }} as id,  -- grain: one address of one type
            *
        from identity_addresses
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            identity_id,
            address_id,
            address_type,
            address_state,
            co_address,
            street_number,
            floor,
            place_name,
            postal_code,
            city,
            country_code,
            address_updated_at
        from identity_addresses_keyed
    )

select *
from final

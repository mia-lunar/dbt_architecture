{{ config(materialized="table", schema="stage") }}

-- Current state of an identity: one row per identity, with the latest value of each attribute.
-- Grain: identity_id
with
    identity_created as (
        select identity_id, happened_at
        from {{ ref("e_identity_identity_identitycreatedv2") }}
        where row_number = 1 and most_recent_sequence
    ),
    identity_birthdate as (
        select identity_id, birthdate
        from {{ ref("e_identity_identity_identitybirthdateupdated") }}
        where row_number = 1 and most_recent_sequence
    ),
    identity_gender as (
        select identity_id, gender
        from {{ ref("e_identity_identity_identitygenderupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    identity_dimension as (
        select
            identity_created.identity_id,
            identity_created.happened_at as created_at,
            identity_birthdate.birthdate,
            identity_gender.gender
        from identity_created
        left join
            identity_birthdate
            on identity_created.identity_id = identity_birthdate.identity_id
        left join
            identity_gender on identity_created.identity_id = identity_gender.identity_id
    )

select *
from identity_dimension

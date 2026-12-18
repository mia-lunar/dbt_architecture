{{ config(materialized="table", schema="stage") }}

-- Current state of an identity: one row per identity, with the latest value of each attribute.
-- Grain: identity_id
with
    all_identities as (
        select *
        from {{ ref("s_identity_registry") }}
    ),
    identity_created_v2 as (
        select *
        from {{ ref("e_identity_identity_identitycreatedv2") }}
        where row_number = 1 and most_recent_sequence
    ),
    identity_deleted as (
        select *
        from {{ ref("e_identity_identity_identitydeleted") }}
        where row_number = 1 and most_recent_sequence
    ),
    identity_birthdate as (
        select *
        from {{ ref("e_identity_identity_identitybirthdateupdated") }}
        where row_number = 1 and most_recent_sequence
    ),
    identity_gender as (
        select *
        from {{ ref("e_identity_identity_identitygenderupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    identity_dimension as (
        select
            all_identities.identity_id,
            identity_created_v2.happened_at as created_at,
            identity_deleted.happened_at as deleted_at,
            identity_birthdate.birth_date,
            identity_gender.gender
        from all_identities
        left join
            identity_created_v2
            on all_identities.identity_id = identity_created_v2.identity_id
        left join
            identity_deleted on all_identities.identity_id = identity_deleted.identity_id
        left join
            identity_birthdate
            on all_identities.identity_id = identity_birthdate.identity_id
        left join
            identity_gender on all_identities.identity_id = identity_gender.identity_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            identity_id,
            created_at,
            deleted_at,
            birth_date,
            gender
        from identity_dimension
    )

select *
from final

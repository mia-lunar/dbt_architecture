{{ config(materialized="table", schema="stage") }}

-- Registry of every identity known to the identity service, from the identity ids in IdentityCreatedV2 and IdentityDeleted.
-- IdentityCreated (v1) is deliberately left out: it covers only a small share of the identities missing from v2,
-- so the gap in v2 stays visible here rather than being masked. Fix the gap upstream.
-- Grain: identity_id. Used as the entity list for s_identity, because no single event holds every id.
with
    identity_created_v2 as (
        select *
        from {{ ref("e_identity_identity_identitycreatedv2") }}
        where row_number = 1
    ),
    identity_deleted as (
        select *
        from {{ ref("e_identity_identity_identitydeleted") }}
        where row_number = 1
    ),

    -- union (not union all) removes the overlap between the two events
    all_identities as (
        select identity_id from identity_created_v2
        union
        select identity_id from identity_deleted
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            identity_id
        from all_identities
    )

select *
from final

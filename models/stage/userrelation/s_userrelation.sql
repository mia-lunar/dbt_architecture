{{ config(materialized="table", schema="stage") }}

-- Current state of a user relation: one row per user relation.
-- Grain: user_relation_id
-- The user relations are taken from UserRelationCreatedV3. This assumes the created event holds every user_relation_id;
-- the relationship tests from the other user relation events to it check this.
-- identity_id, user_relation_type, country_code and created_at come from UserRelationCreatedV3.
-- updated_user_relation_type, updated_country_code and type_updated_at are the latest values from UserRelationTypeUpdated.
-- Each other event contributes only its time: activated_at, signed_up_at, inactivated_at, closed_at and deleted_at.
-- Each event is read with row_number = 1 and most_recent_sequence.
with

    user_relation_created as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationcreatedv3") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_activated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationactivatedv3") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_signed_up as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationsignedupv3") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_inactivated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationinactivated") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_closed as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationclosedv3") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_deleted as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationdeleted") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_type_updated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationtypeupdated") }}
        where row_number = 1 and most_recent_sequence
    ),

    user_relation_dimension as (
        select
            user_relation_created.user_relation_id,
            user_relation_created.identity_id,
            user_relation_created.userrelationtype_type as user_relation_type,
            user_relation_created.userrelationtype_countrycode as country_code,
            user_relation_created.happened_at as created_at,
            user_relation_signed_up.happened_at as signed_up_at,
            user_relation_activated.happened_at as activated_at,
            user_relation_inactivated.happened_at as inactivated_at,
            user_relation_closed.happened_at as closed_at,
            user_relation_deleted.happened_at as deleted_at,
            user_relation_type_updated.happened_at as type_updated_at,
            user_relation_type_updated.userrelationtype_type as updated_user_relation_type,
            user_relation_type_updated.userrelationtype_countrycode as updated_country_code
        from user_relation_created
        left join user_relation_signed_up
            on user_relation_created.user_relation_id = user_relation_signed_up.user_relation_id
        left join user_relation_activated
            on user_relation_created.user_relation_id = user_relation_activated.user_relation_id
        left join user_relation_inactivated
            on user_relation_created.user_relation_id = user_relation_inactivated.user_relation_id
        left join user_relation_closed
            on user_relation_created.user_relation_id = user_relation_closed.user_relation_id
        left join user_relation_deleted
            on user_relation_created.user_relation_id = user_relation_deleted.user_relation_id
        left join user_relation_type_updated
            on user_relation_created.user_relation_id = user_relation_type_updated.user_relation_id
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            user_relation_id,
            identity_id,
            user_relation_type,
            country_code,
            created_at,
            signed_up_at,
            activated_at,
            inactivated_at,
            closed_at,
            deleted_at,
            type_updated_at,
            updated_user_relation_type,
            updated_country_code
        from user_relation_dimension
    )

select *
from final

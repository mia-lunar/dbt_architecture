{{ config(materialized="table", schema="stage") }}

-- Event lifecycle of a user relation: one row per event that happened to a user relation.
-- Purpose: analysts studying how user relations move through their steps, including non-linear flows.
-- Grain: one occurrence of one event (event_name + the id of the event model row); stated by id.
-- This is the union of all events of the user relation entity. It is not a current-state model and
-- not a spine: every occurrence is kept (row_number = 1 only removes duplicate deliveries), so a user relation
-- with two type updates has two type_updated rows. most_recent_sequence is not used.
-- user_relation_type and country_code are the values carried by that event. They are null for inactivated,
-- which carries neither. For type_updated they are the type after the update.
-- The current state of the user relation is in s_userrelation.
with

    user_relation_created as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationcreatedv3") }}
        where row_number = 1
    ),

    user_relation_signed_up as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationsignedupv3") }}
        where row_number = 1
    ),

    user_relation_activated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationactivatedv3") }}
        where row_number = 1
    ),

    user_relation_inactivated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationinactivated") }}
        where row_number = 1
    ),

    user_relation_closed as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationclosedv3") }}
        where row_number = 1
    ),

    user_relation_deleted as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationdeleted") }}
        where row_number = 1
    ),

    user_relation_type_updated as (
        select *
        from {{ ref("e_userrelation_userrelation_userrelationtypeupdated") }}
        where row_number = 1
    ),

    user_relation_events as (
        select
            'created' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_created

        union all

        select
            'signed_up' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_signed_up

        union all

        select
            'activated' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_activated

        union all

        select
            'inactivated' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            cast(null as varchar) as user_relation_type,
            cast(null as varchar) as country_code
        from user_relation_inactivated

        union all

        select
            'closed' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_closed

        union all

        select
            'deleted' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_deleted

        union all

        select
            'type_updated' as event_name,
            id as event_id,
            user_relation_id,
            happened_at,
            userrelationtype_type as user_relation_type,
            userrelationtype_countrycode as country_code
        from user_relation_type_updated
    ),

    user_relation_lifecycle as (
        select
            {{ generate_surrogate_key(["event_name", "event_id"]) }} as id,  -- grain: one occurrence of one event
            user_relation_id,
            event_name,
            happened_at,
            user_relation_type,
            country_code
        from user_relation_events
    ),

    -- final columns, explicitly listed, no renames
    final as (
        select
            id,
            user_relation_id,
            event_name,
            happened_at,
            user_relation_type,
            country_code
        from user_relation_lifecycle
    )

select *
from final

{#
    Purpose:
    Repairs the `most_recent_sequence` flag on an incremental event model, so the flag can
    be trusted by downstream models and by the `unique` test on the entity id column.

    The flag is produced in the model by a window function partitioned by `_entityid`.
    During an incremental run that window only sees the rows in the current batch, so it
    cannot know whether the entity already has a higher `_sequence` stored in the table.
    Two things go wrong:

      1. A late-arriving row is the only row for its entity in the batch, so it is trivially
         the batch maximum and gets flagged, even though a newer sequence is already stored.
      2. The row flagged by an earlier run is never cleared when a newer sequence arrives.

    Both leave more than one flagged sequence per entity, which breaks
    `unique(<entity>_id) where row_number = 1 and most_recent_sequence`.

    Rather than replay each entity's history through the window function, this macro
    enforces the invariant directly after the load: only rows holding the entity's maximum
    `_sequence` may carry the flag. It is idempotent, so it also self-heals rows left
    incorrect by previous runs.

    Note on true duplicates: the predicate clears the flag only on rows STRICTLY below the
    entity maximum. Rows tied at the maximum -- true duplicates sharing an `_entityid` and
    `_sequence` -- all keep the flag, matching the behaviour of the `dense_rank() = 1`
    expression this replaces. Deduplication stays the job of `row_number`, and because the
    tied rows are duplicates it does not matter which one it selects. Ranking the sequence
    with `row_number()` instead would flag only one of a tied pair, which can disagree with
    the `row_number = 1` filter and silently drop the entity altogether.

    Only the boolean is maintained. A true dense rank cannot be repaired by a set-based
    UPDATE without recomputing the window over the whole table, so models using this macro
    should not expose a `sequence_rank` column -- test against the boolean instead.

    Arguments:
    - entity_column:   the event's entity identifier (default '_entityid')
    - sequence_column: the monotonic sequence within the entity (default '_sequence')
    - flag_column:     the boolean column to maintain (default 'most_recent_sequence')

    Usage:
        {{
            config(
                materialized="incremental",
                unique_key="id",
                post_hook="{{ unflagSupersededSequences() }}",
            )
        }}

    The model must select `_entityid` for this to work, and must derive the flag by value
    comparison rather than by rank:

        _sequence = max(_sequence) over (partition by _entityid) as most_recent_sequence

    Note: the target is qualified with `this.identifier` rather than `this`, because
    Redshift will not accept a fully-qualified three-part relation name as a column prefix
    and does not reliably support aliasing the target of an UPDATE.
#}

{%- macro unflagSupersededSequences(
    entity_column='_entityid',
    sequence_column='_sequence',
    flag_column='most_recent_sequence'
) -%}
    {%- if is_incremental() -%}
        update {{ this }}
        set {{ flag_column }} = false
        from (
            select
                {{ entity_column }} as entity_id,
                max({{ sequence_column }}) as max_sequence
            from {{ this }}
            group by 1
        ) as latest
        where {{ this.identifier }}.{{ entity_column }} = latest.entity_id
            and {{ this.identifier }}.{{ sequence_column }} < latest.max_sequence
            and {{ this.identifier }}.{{ flag_column }}
    {%- endif -%}
{%- endmacro -%}

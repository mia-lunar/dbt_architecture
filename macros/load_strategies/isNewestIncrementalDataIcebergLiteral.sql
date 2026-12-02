{#
    Purpose:
    Incremental filter for models that read NESTED columns directly from a native
    Iceberg / s3 source. The standard getLatestIncrementalDayIceberg +
    isNewestIncrementalDataIceberg pair emits a *subquery* predicate, which the
    engine refuses to push into a nested s3 scan
    ("Predicates not yet supported in nested s3 scan").

    Instead, this macro reads the current high-water mark from {{ this }} in Jinja
    (a single round-trip) and emits a plain literal predicate. No `incremental`
    CTE is required, so getLatestIncrementalDayIceberg is not needed alongside it.

    Arguments:
    - load_column:      the source expression to filter on (e.g. datalake_load_column_iceberg())
    - watermark_column: the OUTPUT column in this model that stores the day (default 'event_day')
    - lag_days:         days of overlap to absorb nightly streaming corrections (default 1)

    Usage (replaces both getLatestIncrementalDayIceberg and isNewestIncrementalDataIceberg):
        where
            1 = 1
            {{ isNewestIncrementalDataIcebergLiteral(datalake_load_column_iceberg()) }}
#}

{%- macro isNewestIncrementalDataIcebergLiteral(load_column, watermark_column='event_day', lag_days=1) -%}
    {%- if is_incremental() -%}
        {%- set last_day = dbt_utils.get_single_value(
            "select max(" ~ watermark_column ~ ") from " ~ this, default=none
        ) -%}
        {#- when the table is empty (e.g. sub-sampled test builds) skip the filter so it still refreshes -#}
        {%- if last_day is not none %}
    and {{ load_column }} >= {{ dbt.dateadd('day', -lag_days, "cast('" ~ last_day ~ "' as date)") }}
        {%- endif -%}
    {%- endif -%}

    {#- Optional date window for quick builds. Off unless you pass recent_days, e.g.
        dbt build --target iceberg --vars '{recent_days: 7}' --select <model>
        A windowed run leaves the table without older history, so do a full run
        without the var before relying on the table. -#}
    {%- set recent_days = var('recent_days', none) -%}
    {%- if recent_days is not none %}
    and {{ load_column }} >= current_date - {{ recent_days | int }}
    {%- endif -%}
{%- endmacro -%}

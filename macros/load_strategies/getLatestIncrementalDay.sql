{#
    Purpose:
    This macro creates a CTE named `incremental` that finds the
    most recent `event_day` from the existing incremental model (`{{ this }}`). It is only
    executed during an incremental run.

    How to use:
    - Call this macro when the next statement is a SELECT statement (not a CTE).

    Note: This macro is also a building block and is called by
          `getLatestIncrementalDay_withCTE`.
#}

{%- macro getLatestIncrementalDay(event_day) -%}
{%- if is_incremental() -%}
WITH incremental AS (
    SELECT MAX({{ event_day }}) AS last_updated FROM {{ this }}
)
{%- endif -%}
{%- endmacro -%}

{#
    Purpose:
    This macro calls the `getLatestIncrementalDay` macro

    How to use:
    - Call this macro when the next statement is a CTE. The macro contains a `WITH` and must be the first CTE in the .sql file
#}

{%- macro getLatestIncrementalDay_withCTE(event_day) -%}
{%- if is_incremental() -%}
{{ getLatestIncrementalDay(event_day) }},
{%- else -%}
WITH
{%- endif -%}
{%- endmacro -%}

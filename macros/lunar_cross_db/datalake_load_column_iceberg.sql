{%- macro datalake_load_column_iceberg(alias, node) -%}
    {{ return(adapter.dispatch('datalake_load_column_iceberg')(alias)) }}
{%- endmacro %}

-- for sqlfluff
{%- macro postgres__datalake_load_column_iceberg(alias=none, node=none) -%}
    {{ smart_cast('event_date', 'date')}}
{%- endmacro %}

{%- macro redshift__datalake_load_column_iceberg(alias=none, node=none) -%}
    {%- if alias -%}
        {%- set day_column = alias ~'.event_date' -%}
    {%- else -%}
        {%- set day_column = 'event_date' -%}
    {%- endif -%}
    {{smart_cast(day_column, 'date')}}
{%- endmacro %}

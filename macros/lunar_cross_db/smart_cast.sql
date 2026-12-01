{%- macro smart_cast(column, type, numeric_precision='(10,2)') -%}
    {%- set int_values = ('int', 'integer', 'int64') -%}
    {%- set numeric_values = ('numeric', 'decimal') -%}
    {%- set float_values = ('float','double precision', 'float64', 'double' ) -%}
    {%- set string_values = ('string', 'text','varchar') -%}
    {%- set date_values = ('date') -%}
    {%- set timestamp_without_timezone_values = ('datetime', 'timestamp_without_timezone') -%}
    {%- set time_values = ('time') -%}
    {%- set bool_values = ('bool', 'boolean') -%}

    {% if type.lower() in int_values %}
        {{ cast_to_int(column) }}

    {%- elif type.lower() in numeric_values -%}
        {{ cast_to_numeric(column, numeric_precision) }}

    {%- elif type.lower() in float_values -%}
        {{ cast_to_float(column) }}

    {%- elif type.lower() in string_values -%}
        {{ cast_to_string(column) }}
    {%- elif type.lower() in date_values -%}
        {{ cast_to_date(column) }}

    {%- elif type.lower() in timestamp_without_timezone_values -%}
        {{ cast_to_timestamp_without_timezone(column) }}

    {%- elif type.lower() in bool_values -%}
        {{ cast_to_boolean(column) }}

    {%- elif type.lower() in time_values -%}
        {{ cast_to_time(column) }}

    {%- else -%}
        {{ exceptions.raise_compiler_error("No cast type target, did you forget something? Got " ~ dbt.string_literal(type) ~ " as the data_type input") }}
    {%- endif -%}


{%- endmacro -%}

{%- macro cast_to_int(column) -%}
    {{ safe_cast(column, api.Column.translate_type("integer")) }}
{%- endmacro -%}

{% macro cast_to_numeric(column, numeric_precision) %}
    {%- set numeric_type = value -%}
    {%- set numeric_type -%}
        {%- if target.type == 'redshift' -%}numeric{{numeric_precision}}
        {%- else -%}numeric
        {%- endif -%}
    {%- endset -%}
    {{ safe_cast(column, api.Column.translate_type(numeric_type)) }}
{%- endmacro -%}

{%- macro cast_to_float(column) -%}
    {{ safe_cast(column, api.Column.translate_type("float")) }}
{%- endmacro -%}

{%- macro cast_to_string(column) -%}
    {% if target.type == 'redshift' %}
          CAST({{column}} AS VARCHAR(256))
    {% else %}
        {{ safe_cast(column, api.Column.translate_type("string")) }}
    {%
         endif %}
{%- endmacro -%}

{%- macro cast_to_boolean(column) -%}
    {%- if target.type == 'redshift' -%}

        DECODE({{ column }},
            'false', '0',
            'False','0',
            'no', '0',
            'true', '1',
            'True','1',
            'yes', '1'
        )::integer::boolean

    {%- else -%}
        {{ safe_cast(column, api.Column.translate_type("boolean")) }}
    {%- endif -%}

{%- endmacro -%}

{%- macro cast_to_date(column) -%}
    {{ safe_cast(column, api.Column.translate_type("date")) }}
{%- endmacro -%}

-- Timestamp without timezone macros
{%- macro cast_to_timestamp_without_timezone(column) -%}
  {{ return(adapter.dispatch('cast_to_timestamp_without_timezone')(column)) }}
{%- endmacro -%}

{% macro default__cast_to_timestamp_without_timezone(column) -%}
    {{ safe_cast(column, api.Column.translate_type("timestamp")) }}
{%- endmacro -%}

{%- macro bigquery__cast_to_timestamp_without_timezone(column) -%}
    {{ safe_cast(column, api.Column.translate_type("datetime")) }}
{%- endmacro -%}

{%- macro cast_to_time(column) -%}
  {{ return(adapter.dispatch('cast_to_time')(column)) }}
{%- endmacro -%}

{%- macro default__cast_to_time(column) -%}
    {{ safe_cast(column, api.Column.translate_type("time")) }}
{%- endmacro -%}

{%- macro bigquery__cast_to_time(column) -%}
    {{ safe_cast(column, api.Column.translate_type("time")) }}
{%- endmacro -%}

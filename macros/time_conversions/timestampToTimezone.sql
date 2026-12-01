{% macro timestampToTimezone(timestamp_column)-%}
CONVERT_TIMEZONE('UTC', 'Europe/Copenhagen',  {{ timestamp_column }} )
{%- endmacro %}

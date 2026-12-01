-- Clean string by first removing non-breaking spaces, i.e. CHR(160), and then trimming leading and trailing whitespace.
-- If the cleaned string is empty, return NULL instead
{%- macro clean_string(column)-%}
NULLIF(TRIM(REPLACE({{column}}, CHR(160), '')), '' )
{%- endmacro %}

{%- macro remove_whitespace_from_string(str_to_clean) -%}
  REPLACE( {{ clean_string(str_to_clean) }} , ' ', '')
{%- endmacro -%}

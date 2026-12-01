{#- Overwriting the hash implementation found in dbt_utils/core, so it hashes to int -#}

{%- macro hash(field, type='int') -%}
  {{ return(adapter.dispatch('hash', 'lw_go_events') (field, type)) }}
{%- endmacro -%}


{% macro default__hash(field, type) -%}
    {% if type == 'int' %}
    	farmFingerprint64(cast({{field}} as {{dbt.type_string()}}))
    {% endif %}
	{% if type == 'string' %}
    	MD5(cast({{field}} as {{dbt.type_string()}}))
    {% endif %}

{%- endmacro -%}


{%- macro bigquery__hash(field, type) -%}
    {% if type == 'int' %}
    	FARM_FINGERPRINT(cast({{field}} as {{dbt.type_string()}}))
    {% endif %}
	{% if type == 'string' %}
    	to_hex(MD5((cast({{field}} as {{dbt.type_string()}})) ))
    {% endif %}
{%- endmacro -%}

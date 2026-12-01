{#
    Purpose:
    Decides which schema a model is built in.

    The iceberg target authenticates as a shared Redshift IAM role user that cannot
    create new schemas in the dev database. Like Hubble's dbt_defer_iceberg target,
    it therefore builds every model in the one schema from the profile
    (DBT_REDSHIFT_DEV_SCHEMA), which must already exist and be writable by that role.

    Every other target keeps dbt's default: <target schema>_<custom schema>,
    e.g. analytics_events for a model with schema="events".
#}
{%- macro generate_schema_name(custom_schema_name, node) -%}
    {%- if target.name == "iceberg" -%}
        {{ target.schema | trim }}
    {%- elif custom_schema_name is none -%}
        {{ target.schema | trim }}
    {%- else -%}
        {{ target.schema | trim }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro -%}

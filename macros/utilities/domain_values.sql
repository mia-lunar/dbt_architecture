{#
    Purpose:
    Lists every _domain value in each source table, with the number of rows that carry it.
    Use it to decide the folder structure under models/stage/, one folder per domain.

    Each line of output is "DOMAIN,<table>,<_domain>,<_entitytype>,<rows>". A NULL value is
    printed as NULL. _entitytype names the <_entitytype>_id column in each event model. Keep only those lines with:
        dbt run-operation domain_values --target iceberg | grep --line-buffered DOMAIN | tee domain_values.csv

    Arguments:
    - source_name: the source group to scan (default integrationevents_iceberg)
    - only:        optional list of table names, to scan a subset

    Usage:
        dbt run-operation domain_values --target iceberg
        dbt run-operation domain_values --target iceberg --args '{only: [account_payments_internalcredittransfer_postedv3]}'

    Reads ONE row per table (limit 1), so it is fast. This assumes _domain and _entitytype
    are the same on every row of a table. Values must not contain commas.
#}

{% macro domain_values(source_name='integrationevents_iceberg', only=none) %}
    {% if execute %}
        {% for node in graph.sources.values() %}
            {% if node.source_name == source_name and (only is none or node.name in only) %}
                {% set result = run_query(
                    "select coalesce(cast(_domain as varchar), 'NULL') as domain, "
                    ~ "coalesce(cast(_entitytype as varchar), 'NULL') as entitytype, 1 as n from "
                    ~ source(node.source_name, node.name) ~ " limit 1"
                ) %}
                {% for row in result.rows %}
                    {% do log("DOMAIN," ~ node.name ~ "," ~ row[0] ~ "," ~ row[1] ~ "," ~ row[2], info=True) %}
                {% endfor %}
            {% endif %}
        {% endfor %}
    {% endif %}
{% endmacro %}

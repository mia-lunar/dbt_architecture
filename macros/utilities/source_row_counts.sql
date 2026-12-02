{#
    Purpose:
    Prints the row count of each source table, so you can decide which tables to
    full-refresh and which to build with recent_days.

    Each line of output is "ROWCOUNT,<table>,<rows>". Keep only those lines with:
        dbt run-operation source_row_counts --target iceberg | grep ROWCOUNT > row_counts.csv

    Arguments:
    - source_name: the source group to count (default integrationevents_iceberg)
    - only:        optional list of table names, to count a subset

    Usage:
        dbt run-operation source_row_counts --target iceberg
        dbt run-operation source_row_counts --target iceberg --args '{only: [account_payments_internalcredittransfer_postedv3]}'

    Each table is a full count(*), so the run can take a long time on big tables.
#}

{% macro source_row_counts(source_name='integrationevents_iceberg', only=none) %}
    {% if execute %}
        {% for node in graph.sources.values() %}
            {% if node.source_name == source_name and (only is none or node.name in only) %}
                {% set result = run_query("select count(*) as n from " ~ source(node.source_name, node.name)) %}
                {% set rows = result.columns[0].values()[0] %}
                {% do log("ROWCOUNT," ~ node.name ~ "," ~ rows, info=True) %}
            {% endif %}
        {% endfor %}
    {% endif %}
{% endmacro %}

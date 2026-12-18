{#
    Purpose:
    Lets Elementary store the result of every dbt test (including the failing rows sample)
    in its own tables. Required by Elementary from dbt 1.8. Redshift uses the default
    test materialization, so this is the "any other warehouse" variant.
#}
{% materialization test, default %}
    {{ return(elementary.materialization_test_default()) }}
{% endmaterialization %}

# dbt_architecture

A dbt project for Amazon Redshift that reads the Hubble integration events in the Glue
catalog (`awsdatacatalog`). It follows the conventions in the Hubble data warehouse
docs, so models can be compared with the ones in `lunar-way-hubble-transformations`.

## Layout

```
.
├── dbt_project.yml          Project config, schema and materialisation per layer
├── profiles.yml             Redshift connections: dev, iceberg, prod (env-var driven, no secrets)
├── packages.yml             dbt packages (dbt_utils 1.1.1, same version as Hubble)
├── .env.example             Template for the environment variables
├── macros/
│   ├── load_strategies/     Incremental filters and the superseded-sequence fix
│   ├── lunar_cross_db/      Cross-database casts and the Iceberg day column
│   ├── time_conversions/    timestampToTimezone
│   ├── utilities/           Surrogate keys, string cleaning, schema naming
│   └── ...                  Ported from Hubble, see "Macros" below
├── models/
│   ├── _sources.yml         Every integration event source, one table per event
│   ├── events/              One e_<source table> model per event, schema "events"
│   ├── staging/             Friendly names over events, schema "staging" (not yet started)
│   └── marts/               Consumer-facing tables, schema "marts" (not yet started)
├── analyses/                Ad-hoc SQL that is not materialised
├── seeds/                   Small static CSV reference data
├── snapshots/               SCD type 2 history
└── tests/                   Singular data tests
```

## Sources

All sources live in `models/_sources.yml`, in one `integrationevents_iceberg` source that
points at the `awsdatacatalog` database. Each table is named exactly as in the
warehouse, and the tables are sorted alphabetically. Do not rename sources. A model
reads one with `source("integrationevents_iceberg", "<table name>")`.

## Event models

Each event table gets one model named `e_<table name>`, in `models/events/`, with a
`.yml` file next to it. The pattern comes from the Hubble docs (`model_anatomy`):

- An incremental table with `unique_key="id"` and the `unflagSupersededSequences()`
  post-hook.
- `id` is a surrogate key on `_entityid` and `_sequence`, so one row is one change to one
  entity.
- `most_recent_sequence` marks the latest change per entity. `row_number` flags duplicates,
  which are kept on purpose and filtered downstream.
- `happened_at` is `_timestamp` in Copenhagen time. `event_day` is the load day used by
  the incremental filter.

Event-specific columns come after the standard ones. Their names and types come from the
Glue catalog, which Redshift reads through `awsdatacatalog`. Structs are flattened with the
parent name as a prefix (`payment_amount_value`), strings go through `clean_string`, and
arrays and maps are left out until the stage layer. To refresh the column list:

```bash
data_login DbtDeveloper
export AWS_DEFAULT_REGION=eu-west-1

aws glue get-tables --database-name integrationevents_iceberg --output json \
  | jq -r '.TableList[] | .Name as $t | (((.StorageDescriptor.Columns // [])[] | [$t,"column",.Name,.Type]), ((.PartitionKeys // [])[] | [$t,"partition",.Name,.Type])) | @tsv' \
  > integrationevents_columns.tsv
```

The output file is git-ignored.

## Targets and schemas

There are three targets in `profiles.yml`:

| Target | Auth | Use it for | Schema written to |
|---|---|---|---|
| `dev` | IAM user (`data_login`) | Models that do not read `awsdatacatalog` | `<DBT_REDSHIFT_DEV_SCHEMA>_<custom>`, e.g. `mifu_architecture_events` |
| `iceberg` | `iam_role` | Models that read `integrationevents_iceberg` | `<DBT_REDSHIFT_DEV_SCHEMA>`, with no suffix |
| `prod` | Service account password | Scheduled production runs | `<DBT_REDSHIFT_PROD_SCHEMA>_<custom>`, e.g. `analytics_events` |

The `iceberg` target logs in as the shared `IAMR:DbtDeveloper` role. That role cannot
create schemas in the dev database, so the `iceberg` target writes every model into the
one schema from the profile. This matches Hubble's `dbt_defer_iceberg`. The override is
in `macros/utilities/generate_schema_name.sql`. The schema must already exist and be
writable by that role. Your personal user cannot drop or alter tables it builds, so use
`dbt run-operation --target iceberg` for cleanup.

`dbt` runs one target per invocation. Run Iceberg models with `--target iceberg`, and
keep them out of a command that also runs models on another target.

## Macros

The macros in `macros/` are copied from `lunar-way-hubble-transformations`, so the
models read the same way. Two of Hubble's macros are left out here: `execution_restrict`
and `sub_sample`. Their only job is to pin a run to an Airflow `execution_time` and to
sample data, and this project does not need either yet. If they are added later, they
also need the `execution_time` and `sample_from`/`sample_to` vars in `dbt_project.yml`.

## First-time setup

1. Install dbt with the Redshift adapter. Pin the version the team uses:

   ```bash
   python3 -m venv .venv && source .venv/bin/activate
   pip install "dbt-core>=1.10,<1.11" "dbt-redshift>=1.10,<1.11"
   ```

2. Create your credentials file and fill it in:

   ```bash
   cp .env.example .env
   ```

   The dev user is `<initials>_dbtdeveloper` (for example `mifu_dbtdeveloper`). Set
   `DBT_REDSHIFT_DEV_SCHEMA` to a schema you are allowed to write to.

3. Get AWS credentials, load the variables, install packages, and check the connection:

   ```bash
   data_login DbtDeveloper
   export AWS_DEFAULT_REGION=eu-west-1
   set -a; source .env; set +a
   export DBT_PROFILES_DIR="$(pwd)"
   dbt deps
   dbt debug --target iceberg
   ```

   `dbt debug` should end with `All checks passed!`. The targets log in with IAM, so
   there is no password to manage. Credentials expire, so run `data_login` again
   when they do.

4. Check that the project parses:

   ```bash
   dbt parse
   ```

## Running the Iceberg models

```bash
dbt build --target iceberg --select e_account_management_accountv2_accessremoved
```

The first build of an incremental model loads the whole table, so check the size with
`dbt show` first:

```bash
dbt show --target iceberg --limit 5 --inline \
  "select * from {{ source('integrationevents_iceberg', 'account_management_accountv2_accessremoved') }}"
```

## Git and GitHub

The repository is on `main` and is pushed to `git@github.com:mia-lunar/dbt_architecture.git`.
To set it up on a new machine:

```bash
git clone git@github.com:mia-lunar/dbt_architecture.git
```

## Conventions

- Branches: `feature/<short-topic>`. Merge to `main` through a pull request.
- Commits: short imperative subject lines.
- Naming: `e_<source table>` for event models. Use `stg_<source>__<entity>` for staging,
  `int_<entity>_<verb>` for intermediate, and plain entity names for marts. Downstream
  layers use the same prefixes as Hubble (`s_`, `f_`, `i_`) once they exist.
- Event models use the source table name exactly. Do not tidy it up or rename it.
- Never commit `.env`, `target/`, or `dbt_packages/`.
- Dev and iceberg use IAM login through `data_login`. Prod still uses a password until it
  is moved to IAM.

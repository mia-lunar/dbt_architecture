# dbt_architecture

This is a dbt project to showcase a blueprint of how our data warehouse could look like if we started fresh. It turns the integration iceberg events into tables that people can query. As it is a showcase of how the layers fit together,
only some domains are modelled so far.

## Architecture

Data moves through five layers, and each one reads from the layers before it. Models within a layer may read each other, except event models, which read only their source.

1. **Sources.** One source, `integrationevents_iceberg`, describes every integration event
   table in the catalog. Each table is one event type, and the tables are kept under their
   warehouse names. Placeholder folders for `lwgoevents`, `integrationevents`, `flatfiles` and `eventstreams` exist but are empty, to show where those sources would live.
2. **Events.** Each source table has an event model. An event model is incremental and keeps
   one row per change to an entity. It adds an `id`, the time the event happened in
   Copenhagen time, and flags that say which change is the latest for each entity. Duplicates
   are kept on purpose and filtered out downstream. Column names are lowercase snake_case and stay close to the
   source name, so an entity's key has the same name everywhere it appears. Friendlier names belong further downstream, in the marts and bi layers.
3. **Stage.** Stage models give one current view of an entity. Most are one row per entity,
   built from the entity's created event with the other events joined on. Some are lists of
   entity ids, and some unnest array columns into one row per element. Stage models are
   grouped by the 'domain' value stated in the event itself, this will also always be the first part of the event name as per the convention `[domain]_[entitytype]_[entityid]`.
4. **Marts.** Analytics created and defined tables and reports. This layer has not started.
5. **Bi** bi-tool facing tables. This layer has not started.

The layer is visible in the folder structure. On the dev and prod targets each layer is written to its own schema, with the layer name as a suffix. The iceberg target writes everything to one schema, so check the target before looking for a table.

## Documentation

Documentation is written once and reused. The documentation in the events models are pulled/derived from the service that produces the event. If nothing can be found in the service repo, nothing is written. These descriptions are pulled via Claude and the mounted repo service. Keys (Primary and Foreign) and standard columns (_entityid, _sequence, _timestamp etc) are defined in one shared
file, `models/events/integrationevents_iceberg/_shared_columns.md`, and every model that uses them references that definition, so a change in one place
reaches every model. Event-specific meaning goes on a second line under the reference. Other
columns are described once in their event and copied downstream by a script, so stage and
downstream descriptions match their source.

Two scripts keep this in step. One copies descriptions downstream, and the other checks that
the docs are complete and consistent. Both are in the `scripts` folder, and the detailed usage
is in the scripts themselves.

Each event sets the owning team, taken from service repos CODEOWNERS, in its metadata. Columns are marked as
personal data where we judge them to be, and where the producer marks them as redacted.

## Tests

The tests check the grain of each model and the links between them.

- **Primary keys.** Each event and stage model has a not-null and unique test on its key.
  For event models the uniqueness applies only to the latest change of each entity, so that
  history can repeat keys without failing.
- **Relationships.** Entities are checked against the created event (or first event in the event lifecycle) that should hold all of
  them. These tests are set to warn, so a gap shows up in the run without stopping it. A gap
  is a result to read, not a bug in the test.

Tests run as part of a normal build. A failing test (an error) stops the models downstream of it. A warning is reported but does not stop the build.

## Data catalogue

The catalogue is dbt's docs site: lineage, model and column descriptions, and meta, built from
the yml files. It runs on your machine only.

```
scripts/docs_site.sh          # generates the site and serves it at http://localhost:8080
scripts/docs_site.sh 8081     # another port
```

Build the models first (the catalog reads column types from the iceberg schema). Stop the
server with Ctrl+C. Nothing is published.

## Data quality monitoring

[Elementary](https://www.elementary-data.com/) (open source) watches the project. Its dbt
package, listed in `packages.yml`, stores every run, every test result and the project
metadata in tables next to the models. The `edr` command line tool reads those tables and
builds an HTML report and alerts.

Where the tables end up: on the `iceberg` target everything lives in the one schema from the
profile (see `generate_schema_name`), so the Elementary tables sit next to the models. On the
other targets they go to `<schema>_elementary`.

Set up once per schema:

1. `dbt deps`
2. `dbt run --select elementary --target iceberg` creates the (mostly empty) Elementary tables.
3. Run tests as usual. Results are collected by the `elementary_materialization.sql` macro
   and the package's on-run-end hooks, so no extra step is needed after the first run.

Use the report:

```
pip install 'elementary-data[dbt1-redshift]'    # in a separate environment from dbt
edr report --profile-target iceberg --project-dir . --profiles-dir .
```

`edr` uses the `elementary` profile in `profiles.yml`, which mirrors the dbt targets. Anomaly
tests (for example `elementary.volume_anomalies`, `elementary.freshness_anomalies`) can be
added to a model's yml when wanted. They are not added yet.

## Getting started

You need access to the AWS account and the Redshift cluster, and a schema of your own to write
to. Ask the data team for the details.

1. Install dbt with the Redshift adapter, pinned to the versions the team uses. The project
   file `packages.yml` lists the dbt packages.
2. Copy `.env.example` to `.env` and fill it in. The file lists what each variable is for.
3. Get temporary AWS credentials with `data_login`. The connection uses IAM, so there is no
   password to store.
4. Check the connection and parse the project. Use the `iceberg` target for event and stage
   models, since they read the catalog.

## Where things are

```
dbt_architecture/
├── dbt_project.yml           Project settings: layer schemas and materialisations
├── profiles.yml              Connection targets: dev, iceberg and prod
├── packages.yml              dbt packages used by the project (dbt_utils, elementary)
├── .env.example              Template for the environment variables
├── macros/                   Reusable SQL, mostly copied from the Hubble repository
├── models/
│   ├── _sources.yml          All sources
│   ├── events/
│   │   ├── flatfiles/                    Event models sourced from flatfiles
│   │   ├── integrationevents/            Event models sourced from integrationevents
│   │   ├── integrationevents_iceberg/    Event models sourced from iceberg
│   │   ├── lwgoevents/                   Event models sourced from lwgoevents
│   │   └── [source]/                     etc.
│   ├── stage/                Stage models, one folder per domain (domain as per the event `_domain` value)
│   │   ├── identity/                     Stage models build on identity domain events
│   │   │   ├── s_identity/                     Current state identity model
│   │   │   ├── s_identity_registry/            Identity_id spine column (when relevant)
│   │   │   └── s_identity_[column]_unnested/   Unnested current state identity array column (when relevant)
│   │   ├── organisation/                 Stage models build on organisation domain events
│   │   │   ├── s_organisation/                 Current state organisation model
│   │   │   └── s_organisation_party/           Current state organisation party model
│   │   └── [_domain]/                   etc.
│   │   │   ├── s_[domain]/                     Current state [domain] model
│   │   │   ├── s_[domain]_registry/            [domain]_id spine column (when relevant)
│   │   │   └── s_[domain]_[column]_unnested/   Unnested current state [domain] array column (when relevant)
│   ├── marts/                Marts layer (not started)
│   └── bi/                   BI layer (not started)
├── scripts/                  Documentation tools and the batch build
└── tests/                    Custom data tests
```
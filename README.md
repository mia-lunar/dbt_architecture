# dbt_architecture

An empty dbt project for Amazon Redshift, set up so the team can connect to the
warehouse before any models exist. Models, tests, CI, and docs come next.

## Layout

```
.
├── dbt_project.yml     Project config, with schema and materialisation per layer
├── profiles.yml        Redshift connection (env-var driven, no secrets)
├── .env.example        Template for the environment variables
├── analyses/           Ad-hoc SQL that is not materialised
├── macros/             Reusable Jinja macros
├── models/
│   ├── staging/        1:1 with source tables, light cleaning, views
│   ├── intermediate/   Joins and business logic, views
│   └── marts/          Consumer-facing tables
├── seeds/              Small static CSV reference data
├── snapshots/          SCD type 2 history
└── tests/              Singular data tests
```

Schemas per target: a dev run writes to `DBT_REDSHIFT_DEV_SCHEMA` (default `dbt_dev`),
so staging goes to `dbt_dev_staging`, and so on. Prod writes to
`DBT_REDSHIFT_PROD_SCHEMA` (default `analytics`), so the names become `analytics_staging`,
`analytics_marts`, and so on, unless a custom `generate_schema_name` macro is added later.

## First-time setup

1. Install dbt with the Redshift adapter. Pin the version the team uses:

   ```bash
   python3 -m venv .venv && source .venv/bin/activate
   pip install "dbt-redshift>=1.10,<1.11"
   ```

2. Create your credentials file and fill it in:

   ```bash
   cp .env.example .env
   ```

3. Get AWS credentials, load the variables, and check the connection:

   ```bash
   data_login DbtDeveloper
   export AWS_DEFAULT_REGION=eu-west-1
   set -a; source .env; set +a
   export DBT_PROFILES_DIR="$(pwd)"
   dbt debug
   ```

   `dbt debug` should end with `All checks passed!`. The dev target logs in with IAM,
   so there is no password to manage. Credentials expire, so run `data_login` again
   when they do.

4. Check that the project parses:

   ```bash
   dbt parse
   ```

## Git and GitHub

The repository is initialised locally with `main` as the default branch.
To connect it to GitHub:

```bash
# Option A: GitHub CLI, creates the empty remote and pushes
gh repo create <org>/dbt_architecture --private --source=. --push

# Option B: create an empty repo in the GitHub UI, then
git remote add origin git@github.com:<org>/dbt_architecture.git
git push -u origin main
```

Create the repo empty, with no README or .gitignore, so there is no conflict with
the local history.

## Conventions

- Branches: `feature/<short-topic>`. Merge to `main` through a pull request.
- Commits: short imperative subject lines.
- Naming: `stg_<source>__<entity>` for staging, `int_<entity>_<verb>` for intermediate,
  and plain entity names for marts (`customers`, `orders`).
- Never commit `.env`, `target/`, or `dbt_packages/`.
- Dev uses IAM login through `data_login`. Prod still uses a password until it is moved to IAM.

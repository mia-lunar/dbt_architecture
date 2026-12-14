#!/usr/bin/env bash
# Builds the dbt docs site (catalogue) from the project and serves it on this machine only.
# Lineage, model and column descriptions, and meta (pii, redact, producer) all come from the
# yml files. The catalog step reads column types from Redshift, so the models must be built
# in the iceberg schema first (see README). Nothing is published; the site is only reachable
# at http://localhost:8080 while this script runs.
# Usage: scripts/docs_site.sh [port]   (default 8080)
set -euo pipefail
cd "$(dirname "$0")/.."
port="${1:-8080}"

dbt docs generate --target iceberg
dbt docs serve --port "$port" --no-browser

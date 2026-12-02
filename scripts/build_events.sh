#!/usr/bin/env bash
# Builds all event models in three batches, sized by source_row_counts (2026-12-02).
#   full_refresh   (<= 5M rows)   : whole history, --full-refresh
#   recent_days_7  (5M - 90M)     : last 7 days
#   recent_days_2  (>= 90M)       : last 2 days
# Usage: scripts/build_events.sh [full|7|2|all]   (default all)
set -euo pipefail
cd "$(dirname "$0")/.."
batch="${1:-all}"
sel() { tr '\n' ' ' < "scripts/$1.txt"; }

if [[ "$batch" == full || "$batch" == all ]]; then
  dbt build --target iceberg --full-refresh --select $(sel full_refresh)
fi
if [[ "$batch" == 7 || "$batch" == all ]]; then
  dbt build --target iceberg --full-refresh --vars '{recent_days: 7}' --select $(sel recent_days_7)
fi
if [[ "$batch" == 2 || "$batch" == all ]]; then
  dbt build --target iceberg --full-refresh --vars '{recent_days: 2}' --select $(sel recent_days_2)
fi

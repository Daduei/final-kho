#!/bin/bash
# Runs once, when the volume is empty. TPCH_SCALE=1 is about 1 GB.
set -euo pipefail
export DSS_CONFIG=/tpch DSS_PATH=$(mktemp -d)
run() { psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" "$@"; }
load() { # dbgen table code, then the tables it writes
  local code=$1; shift
  /tpch/dbgen -q -f -s "${TPCH_SCALE:-1}" -T "$code"
  for t in "$@"; do run -c "\copy $t from '$DSS_PATH/$t.tbl' delimiter '|'"; rm "$DSS_PATH/$t.tbl"; done
}
run -f /tpch/tables.sql
pids=()
load l nation region & pids+=($!)
load c customer & pids+=($!)
load s supplier & pids+=($!)
load P part & pids+=($!)
load S partsupp & pids+=($!)
load O orders & pids+=($!)
load L lineitem & pids+=($!)
for p in "${pids[@]}"; do wait "$p"; done
run -f /tpch/keys.sql

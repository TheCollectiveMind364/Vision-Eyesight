#!/usr/bin/env bash
# Runs the INV-10 tests against a throwaway Postgres.
#
#   DATABASE_URL set   -> uses that database (CI service container). It must be empty.
#   DATABASE_URL unset -> starts a temporary local cluster (needs Postgres 15+ binaries).
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"

run_sql() {
  psql "$1" -v ON_ERROR_STOP=1 -q -f "$root/tests/supabase_shim.sql"
  for m in "$root"/migrations/*.sql; do
    psql "$1" -v ON_ERROR_STOP=1 -q -f "$m"
  done
  psql "$1" -v ON_ERROR_STOP=1 -q -f "$root/tests/helpers.sql" >/dev/null
  for t in "$root"/tests/test_*.sql; do
    echo "# $(basename "$t")"
    psql "$1" -v ON_ERROR_STOP=1 -q -f "$t" 2>&1 | sed -E 's/^psql:[^ ]+ NOTICE:  //'
    [[ "${PIPESTATUS[0]}" == "0" ]] || return 1
  done
}

if [[ -n "${DATABASE_URL:-}" ]]; then
  run_sql "$DATABASE_URL"
  exit 0
fi

bindir="${PG_BINDIR:-$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1)}"
[[ -x "$bindir/initdb" ]] || { echo "Postgres binaries not found; set PG_BINDIR or DATABASE_URL" >&2; exit 2; }

tmp="$(mktemp -d)"
as_pg=()
if [[ "$(id -u)" == "0" ]]; then
  chown postgres "$tmp"
  as_pg=(runuser -u postgres --)
fi
cleanup() { "${as_pg[@]}" "$bindir/pg_ctl" -D "$tmp/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$tmp"; }
trap cleanup EXIT

"${as_pg[@]}" "$bindir/initdb" -D "$tmp/data" -U postgres -A trust >/dev/null
"${as_pg[@]}" "$bindir/pg_ctl" -D "$tmp/data" -o "-k $tmp -c listen_addresses=''" -l "$tmp/log" -w start >/dev/null
url="postgresql://postgres@/postgres?host=$tmp"
run_sql "$url"

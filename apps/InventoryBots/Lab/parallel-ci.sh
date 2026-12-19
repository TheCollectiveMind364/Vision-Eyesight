#!/bin/sh
# The existing Linux lab runner has PostgreSQL 16. Keep normal npm tests offline.
set -eu
if [ "${GITHUB_ACTIONS:-}" != true ] || [ "${RUNNER_OS:-}" != Linux ]; then
  echo 'Parallel PostgreSQL test skipped outside Linux Actions. See Lab README.'
  exit 0
fi
if ! ls /usr/lib/postgresql/*/bin/initdb 2>/dev/null | grep -Eq '/(1[6-9]|[2-9][0-9])/bin/'; then
  sudo apt-get update -qq
  sudo apt-get install -y postgresql-16
fi
python3 -m venv "$RUNNER_TEMP/inventory-test-env"
py="$RUNNER_TEMP/inventory-test-env/bin/python"
"$py" -m pip install --disable-pip-version-check psycopg2-binary==2.9.11
"$py" parallel.py

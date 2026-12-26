#!/usr/bin/env bash
set -euo pipefail

# The platform fixture creates local roles/schemas; never run it against a real DB.
if [[ "${PGHOST:-}" != "127.0.0.1" || "${PGDATABASE:-}" != "projectflow_migration_014_test" ]]; then
  echo "Expected a disposable local projectflow_migration_014_test database" >&2
  exit 2
fi
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-012-platform.sql
target=supabase/migrations/202609280014_advanced_planning.sql
for migration in supabase/migrations/*.sql; do
  psql -X -v ON_ERROR_STOP=1 -v VERBOSITY=verbose -1 -f "$migration"
  echo "PASS $migration"
  if [[ "$migration" == "$target" ]]; then
    break
  fi
done
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-014-regression.sql

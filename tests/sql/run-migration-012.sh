#!/usr/bin/env bash
set -euo pipefail

# This fixture creates mock platform schemas/roles, so never point it at a live DB.
if [[ "${PGHOST:-}" != "127.0.0.1" || "${PGDATABASE:-}" != "projectflow_migration_012_test" ]]; then
  echo "Expected a disposable local projectflow_migration_012_test database" >&2
  exit 2
fi
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-012-platform.sql
target=supabase/migrations/202609280012_production_automation_scheduler.sql
for migration in supabase/migrations/*.sql; do
  if [[ "$migration" == "$target" ]]; then
    break
  fi
  psql -X -v ON_ERROR_STOP=1 -1 -f "$migration"
  echo "PASS $migration"
done
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-012-seed.sql
psql -X -v ON_ERROR_STOP=1 -1 -f "$target"
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-012-regression.sql
# Reapplying the migration must not replace correct function objects or alter legacy data.
psql -X -v ON_ERROR_STOP=1 -1 -f "$target"
psql -X -v ON_ERROR_STOP=1 -f tests/sql/migration-012-regression.sql

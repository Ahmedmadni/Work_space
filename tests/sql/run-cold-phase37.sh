#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

# Deliberately refuse all but a dedicated, local and empty test database.
if [[ "${PGHOST:-}" != "127.0.0.1" || "${PGDATABASE:-}" != "projectflow_cold_phase37_test" ]]; then
  echo "Expected disposable local projectflow_cold_phase37_test database" >&2
  exit 2
fi
psql_cmd=(psql -X -v ON_ERROR_STOP=1)
# With a port-mapped Docker service the server-side address is a container IP;
# PGHOST above still requires a loopback client connection to the test service.
identity="$("${psql_cmd[@]}" -Atc "select current_database() || '|' || (current_setting('server_version_num')::int / 10000)")"
[[ "$identity" == "projectflow_cold_phase37_test|16" ]] || { echo "Unexpected database/version: $identity" >&2; exit 2; }
empty="$("${psql_cmd[@]}" -Atc "select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname in ('public','auth','storage','realtime')")"
[[ "$empty" == "0" ]] || { echo "Database is not empty" >&2; exit 2; }
"${psql_cmd[@]}" -c "select version(),current_database(),inet_server_addr();"
echo "PASS empty local PostgreSQL 16 database"

# Exactly the 24 sorted migration blobs from #72, not a partial or changed list.
manifest=tests/sql/cold-phase37-migrations.sha1
mapfile -t expected_paths < <(awk '{print $2}' "$manifest")
actual_paths=(supabase/migrations/*.sql)
[[ ${#expected_paths[@]} == 24 && ${#actual_paths[@]} == 24 ]]
diff -u <(printf '%s\n' "${expected_paths[@]}") <(printf '%s\n' "${actual_paths[@]}")

verify_blob() {
  local expected="$1" path="$2" actual
  actual="$(git hash-object -- "$path")"
  [[ "$actual" == "$expected" ]] || { echo "Blob mismatch: $path" >&2; exit 1; }
  printf 'Verified %s  %s\n' "$actual" "$path"
}
while read -r sha path; do
  verify_blob "$sha" "$path"
done < "$manifest"
platform=tests/sql/migration-012-platform.sql
phase37=phase37-source/supabase/migrations/202610060025_executive_meeting_governance.sql
regression=phase37-source/tests/sql/executive-meeting-action-regression.sql
verify_blob 1b06b382d518c3c01a670869e905ad60f0ee831f "$platform"
verify_blob 7b2585b8e8f960d8baeee1211336b8fdcc4936e6 "$phase37"
verify_blob e83de803a96365856e116802f9c0328bead43af1 "$regression"

echo "PASS exact 24 #72 migration blobs, platform-only fixture and 2 pinned #70 blobs"
# No application setup fixtures: the pinned platform file only supplies Auth/Storage/Realtime.
"${psql_cmd[@]}" -f "$platform"
number=0
for migration in "${actual_paths[@]}" "$phase37"; do
  "${psql_cmd[@]}" -v VERBOSITY=verbose -1 -f "$migration"
  number=$((number+1))
  printf 'PASS migration %02d/25 %s\n' "$number" "$migration"
done
[[ "$number" == 25 ]]
echo "PASS 25/25 cold migrations"

# Run the actual unmodified #70 regression only after all real migrations.
"${psql_cmd[@]}" -v VERBOSITY=verbose -1 -f "$regression"
"${psql_cmd[@]}" -c 'select version,label from public.projectflow_schema_versions order by version;'
[[ "$("${psql_cmd[@]}" -Atc "select count(*) from public.projectflow_schema_versions where version=25")" == 1 ]]
echo "PASS original #70 regression with actual predecessor application functions"

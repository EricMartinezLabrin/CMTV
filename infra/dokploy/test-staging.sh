#!/usr/bin/env bash
set -euo pipefail
umask 077

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
scratch="$(mktemp -d)"
project="cmtv-staging-test-$(openssl rand -hex 6)"

compose() {
  docker compose --env-file /dev/null --project-name "$project" --file docker-compose.yml "$@"
}

cleanup() {
  local status=$?
  trap - EXIT
  if (( status != 0 )); then
    compose ps --all || true
    compose logs --tail 25 || true
  fi
  compose down --volumes || status=1
  rm -f -- "$scratch"/{backup.dump,backup.sha256}
  rmdir -- "$scratch"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

compose config --quiet
compose up --build --wait --wait-timeout 150

health() {
  compose exec -T cmtv-api node -e '
    const [phase, expected] = process.argv.slice(1)
    const url = new URL(phase, "http://127.0.0.1:3000/v1/health/")
    fetch(url, { signal: AbortSignal.timeout(5000) }).then(async (response) => {
      const body = await response.json()
      const valid = response.status === Number(expected) && response.headers.has("x-request-id")
        && body.status === (expected === "200" ? "ok" : "unavailable")
      if (!valid) process.exitCode = 1
    }).catch(() => { process.exitCode = 1 })
  ' "$1" "$2"
}

health live 200
health ready 200
compose exec -T cmtv-api node -e '
  fetch("http://127.0.0.1:3000/v1/auth/login", {
    method: "POST", headers: { "content-type": "application/json" },
    body: JSON.stringify({ username: "fixture-inexistente", password: "fixture-local" })
  }).then((response) => { if (response.status !== 401) process.exitCode = 1 })
    .catch(() => { process.exitCode = 1 })
'
identity_hash="$(compose exec -T cmtv-api node -e '
  const { createHash } = require("node:crypto")
  const fs = require("node:fs")
  const hash = createHash("sha256")
  for (const path of [process.env.AUTH_ACCESS_KEY_FILE, process.env.AUTH_MFA_KEY_FILE]) hash.update(fs.readFileSync(path))
  console.log(hash.digest("hex"))
')"
test "$(docker network inspect --format '{{.Internal}}' "${project}_data")" = true
for service in postgres redis; do
  container="$(compose ps -q "$service")"
  test "$(docker inspect --format '{{len .HostConfig.PortBindings}}' "$container")" = 0
  test "$(docker inspect --format '{{len .NetworkSettings.Networks}}' "$container")" = 1
done
api_container="$(compose ps -q cmtv-api)"
test "$(docker inspect --format '{{len .HostConfig.PortBindings}}' "$api_container")" = 0
test "$(compose exec -T cmtv-api id -u)" != 0
migrate_container="$(compose ps -aq migrate)"
test "$(docker inspect --format '{{.State.ExitCode}}' "$migrate_container")" = 0
migrate_image="$(docker inspect --format '{{.Image}}' "$migrate_container")"
docker run --rm --network none --entrypoint sh "$migrate_image" -ec '
  test "$(id -u)" != 0
  test ! -d /workspace
  test -f prisma/schema.prisma
  test -r node_modules/prisma/build/index.js
'
for service in init-secrets migrate cmtv-api postgres redis; do
  container="$(compose ps -aq "$service")"
  test -n "$container"
  test -z "$(docker inspect --format '{{range .Mounts}}{{if eq .Type "bind"}}bind{{end}}{{end}}' "$container")"
done
api_image="$(docker inspect --format '{{.Image}}' "$api_container")"
docker run --rm --network "${project}_default" --entrypoint node "$api_image" -e '
  const dns = require("node:dns").promises
  Promise.allSettled(["postgres", "redis"].map((host) => dns.lookup(host)))
    .then((results) => {
      if (results.some((result) => result.status === "fulfilled")) process.exitCode = 1
    })
'

compose stop redis
health live 200
health ready 503
compose up --wait --wait-timeout 60 redis
for attempt in {1..10}; do
  if health ready 200; then break; fi
  if [[ "$attempt" == 10 ]]; then exit 1; fi
  sleep 1
done

psql() {
  compose exec -T postgres psql -X -qAt --set ON_ERROR_STOP=1 --username cmtv "$@"
}

grants="$(psql --dbname cmtv_staging <<'SQL'
SELECT has_schema_privilege('cmtv_app', 'public', 'CREATE'),
       has_table_privilege('cmtv_app', '"OutboxEvent"', 'SELECT'),
       has_table_privilege('cmtv_app', '"OutboxEvent"', 'INSERT');
SQL
)"
test "$grants" = 'f|t|f'

psql --dbname cmtv_staging --command "
  INSERT INTO \"AuditEvent\" (id, action, \"resourceType\", \"resourceId\", result)
  VALUES ('41762ba2-c809-4a86-ba24-bc5cc793a0b0', 'fixture.backup', 'staging', 'restorable', 'ok');
"
# Simulate a fresh Dokploy rollout with the existing volumes.
compose up --force-recreate --wait --wait-timeout 120
identity_hash_after="$(compose exec -T cmtv-api node -e '
  const { createHash } = require("node:crypto")
  const fs = require("node:fs")
  const hash = createHash("sha256")
  for (const path of [process.env.AUTH_ACCESS_KEY_FILE, process.env.AUTH_MFA_KEY_FILE]) hash.update(fs.readFileSync(path))
  console.log(hash.digest("hex"))
')"
test "$identity_hash" = "$identity_hash_after"
health live 200
health ready 200
compose exec -T postgres pg_dump --format=custom --username cmtv cmtv_staging > "$scratch/backup.dump"
(
  cd "$scratch"
  sha256sum backup.dump > backup.sha256
  sha256sum --check backup.sha256
)
compose exec -T postgres createdb --username cmtv cmtv_restore_drill
compose exec -T postgres pg_restore --username cmtv --dbname cmtv_restore_drill \
  --single-transaction --exit-on-error --no-owner --no-privileges < "$scratch/backup.dump"
restored_marker="$(psql --dbname cmtv_restore_drill <<'SQL'
SELECT result FROM "AuditEvent" WHERE action = 'fixture.backup';
SQL
)"
test "$restored_marker" = ok
migrations='SELECT count(*) FROM "_prisma_migrations" WHERE finished_at IS NOT NULL'
test "$(psql --dbname cmtv_restore_drill --command "$migrations")" = \
  "$(psql --dbname cmtv_staging --command "$migrations")"
printf '%s\n' 'Staging sintético verificado: primer arranque, redes privadas, redespliegue y restauración.'

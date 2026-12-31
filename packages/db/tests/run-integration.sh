#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.."
test_project="cmtv-db-test-$(node -p "require('node:crypto').randomUUID()")"
export POSTGRES_PASSWORD
POSTGRES_PASSWORD="$(node -p "require('node:crypto').randomBytes(24).toString('hex')")"
export POSTGRES_DB=cmtv_test POSTGRES_PORT=0 REDIS_PORT=0

if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  echo "::add-mask::$POSTGRES_PASSWORD"
fi

compose() {
  docker compose --env-file /dev/null --file compose.dev.yml --project-name "$test_project" "$@"
}

cleanup() {
  compose down --volumes
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

compose up --detach --wait --wait-timeout 90
postgres_address="$(compose port postgres 5432)"
test "${postgres_address%:*}" = '127.0.0.1'
redis_address="$(compose port redis 6379)"
test "${redis_address%:*}" = '127.0.0.1'
db_prefix="postgresql://cmtv:$POSTGRES_PASSWORD@$postgres_address"
export DATABASE_URL="$db_prefix/cmtv_test"
export TEST_SNAPSHOT_DATABASE_URL="$db_prefix/cmtv_test_snapshot"
export REDIS_URL="redis://$redis_address"

identity_password="$(node -p "require('node:crypto').randomBytes(24).toString('hex')")"
export TEST_IDENTITY_DATABASE_URL="postgresql://cmtv_app:$identity_password@$postgres_address/cmtv_test"
compose exec -T postgres psql -X --username cmtv --dbname cmtv_test --set ON_ERROR_STOP=1 \
  --set "identity_password=$identity_password" <<'SQL'
CREATE ROLE cmtv_app LOGIN PASSWORD :'identity_password';
GRANT USAGE ON SCHEMA public TO cmtv_app;
ALTER DEFAULT PRIVILEGES FOR ROLE cmtv IN SCHEMA public GRANT SELECT ON TABLES TO cmtv_app;
SQL
unset identity_password

pnpm --filter @cmtv/db db:validate
pnpm build
pnpm --filter @cmtv/db db:migrate
pnpm --filter @cmtv/db db:migrate
pnpm --filter @cmtv/db db:seed
pnpm --filter @cmtv/db db:seed

baseline=20261229000100_init
compose exec -T postgres createdb --username cmtv cmtv_test_baseline
compose exec -T postgres createdb --username cmtv cmtv_test_snapshot
compose exec -T postgres psql -X --username cmtv --dbname cmtv_test_baseline --set ON_ERROR_STOP=1 \
  < "packages/db/prisma/migrations/$baseline/migration.sql"
compose exec -T postgres psql -X --username cmtv --dbname cmtv_test_baseline --set ON_ERROR_STOP=1 \
  < packages/db/tests/fixtures/baseline.sql
DATABASE_URL="$db_prefix/cmtv_test_baseline" \
  pnpm --filter @cmtv/db exec prisma migrate resolve --applied "$baseline"
compose exec -T postgres pg_dump --username cmtv --no-owner --no-privileges cmtv_test_baseline \
  | compose exec -T postgres psql -X --username cmtv --dbname cmtv_test_snapshot --set ON_ERROR_STOP=1 --quiet
compose exec -T postgres psql -X --username cmtv --dbname cmtv_test_snapshot --set ON_ERROR_STOP=1 \
  --command "ALTER DATABASE cmtv_test_snapshot SET TIME ZONE 'America/Mexico_City'"
DATABASE_URL="$TEST_SNAPSHOT_DATABASE_URL" \
  pnpm --filter @cmtv/db db:migrate

test "$(compose exec -T redis redis-cli --raw ping)" = PONG
pnpm --filter @cmtv/db test:integration
pnpm --filter @cmtv/api test:integration
pnpm --filter @cmtv/db exec prisma migrate diff --from-config-datasource --to-schema prisma/schema.prisma --exit-code

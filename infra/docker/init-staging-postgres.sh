#!/usr/bin/env bash
(
  set -euo pipefail
  CMTV_POSTGRES_APP_PASSWORD="$(cat /run/cmtv-secrets/postgres-app/password)"
  export CMTV_POSTGRES_APP_PASSWORD
  psql -X --quiet --set ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
\getenv app_password CMTV_POSTGRES_APP_PASSWORD
CREATE ROLE cmtv_app LOGIN PASSWORD :'app_password';
GRANT CONNECT ON DATABASE cmtv_staging TO cmtv_app;
GRANT USAGE ON SCHEMA public TO cmtv_app;
ALTER DEFAULT PRIVILEGES FOR ROLE cmtv IN SCHEMA public GRANT SELECT ON TABLES TO cmtv_app;
SQL
)

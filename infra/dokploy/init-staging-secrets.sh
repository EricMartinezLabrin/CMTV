#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 1 || "$1" != /* ]]; then
  echo 'Indica una ruta absoluta nueva para los secretos de staging.' >&2
  exit 2
fi

directory="$1"
mkdir -m 0700 -- "$directory"
openssl rand -hex 32 > "$directory/postgres_password"
openssl rand -hex 32 > "$directory/postgres_app_password"
openssl rand -hex 32 > "$directory/redis_password"
redis_hash="$(tr -d '\n' < "$directory/redis_password" | sha256sum | cut -d ' ' -f 1)"
printf 'user default on #%s +ping +info +select +client|setinfo +client|setname\n' \
  "$redis_hash" > "$directory/redis_acl"

# Compose file secrets are bind-mounted and consumed by different non-root UIDs.
# The containing directory stays private on the host.
chmod 0444 -- "$directory"/{postgres_password,postgres_app_password,redis_password,redis_acl}

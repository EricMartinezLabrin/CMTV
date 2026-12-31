# Staging de CMTV en Dokploy

El stack de staging corre en un proyecto propio en el VPS, con PostgreSQL, Redis y volúmenes exclusivos. La API escucha en el puerto 3000 del contenedor. PostgreSQL y Redis pertenecen únicamente a la red interna `data`. La configuración base no publica puertos en el host. El servidor local de contenido queda fuera de este stack.

## Preparar el servicio

1. En Dokploy, crea el proyecto de staging de CMTV y añade un servicio **Docker Compose** en el VPS. Usa el proveedor Git autorizado para seleccionar el ref revisado y la ruta `compose.staging.yml`. Deja el autodespliegue desactivado. Si expones staging por HTTPS, asocia el dominio aprobado únicamente a `cmtv-api`, puerto 3000, y verifica la configuración en **Preview Compose**. [Configuración Compose de Dokploy](https://docs.dokploy.com/docs/core/docker-compose), [dominios](https://docs.dokploy.com/docs/core/docker-compose/domains)
2. Bajo una cuenta operativa autorizada del VPS, ejecuta `bash infra/dokploy/init-staging-secrets.sh /ruta/privada/cmtv-staging`. Sustituye la ruta por un directorio absoluto nuevo, fuera del checkout, con un padre que ya exista. Guarda una copia protegida según la política de secretos. Define únicamente `CMTV_STAGING_SECRETS_DIR` con esa ruta en el entorno del servicio de Dokploy. Los archivos se montan en los contenedores que los necesitan. Conserva el directorio entre despliegues. [Secretos de Docker Compose](https://docs.docker.com/compose/how-tos/use-secrets/)
3. Comprueba la memoria y el espacio disponibles antes del build o del arranque. Dokploy ejecuta Docker Compose con los límites del manifiesto. PostgreSQL inicializa un rol de lectura para la API y conserva su rol de administración para migraciones y backups. El servicio `migrate` aplica `prisma migrate deploy` y termina. La API empieza después de una migración exitosa, y su healthcheck requiere PostgreSQL migrado y Redis. Inspecciona el resultado de la migración antes de dar acceso al entorno. [Orden de inicio de Compose](https://docs.docker.com/compose/how-tos/startup-order/)
4. Verifica desde el contenedor `cmtv-api` los endpoints `/v1/health/live` y `/v1/health/ready`. Confirma en los contenedores de PostgreSQL y Redis que carecen de mapeos de puertos al host y pertenecen solo a `data`. El acceso desde el exterior, si se aprueba un dominio, pasa por el proxy del VPS.

## Backup y restauración

En la pestaña **Backups** del servicio Compose, configura PostgreSQL con el destino de respaldo aprobado y con acceso privado. Realiza primero un respaldo de prueba y comprueba que aparece en ese destino. El respaldo de Redis no forma parte de la recuperación básica. PostgreSQL conserva el estado autoritativo. [Backups de Dokploy](https://docs.dokploy.com/docs/core/databases/backups)

Para una prueba manual, usa los comandos siguientes desde la raíz del checkout del **staging**. Usa como `CMTV_STAGING_PROJECT` el nombre exacto del proyecto Compose de staging en Dokploy. Configura `CMTV_STAGING_SECRETS_DIR` y usa un directorio de respaldo privado. El destino de restauración se crea vacío en la misma instancia de staging para este simulacro. Si existe, `createdb` detiene el procedimiento antes de restaurar.

```bash
set -euo pipefail
umask 077
: "${CMTV_STAGING_PROJECT:?Configura el nombre del proyecto Compose de staging}"
: "${CMTV_STAGING_SECRETS_DIR:?Configura el directorio de secretos de staging}"
dc() { docker compose -p "$CMTV_STAGING_PROJECT" -f compose.staging.yml "$@"; }
dump="$(mktemp ./cmtv-staging-XXXXXX.dump)"
dc exec -T postgres pg_dump -U cmtv -Fc cmtv_staging > "$dump"
sha256sum "$dump" > "$dump.sha256"
sha256sum -c "$dump.sha256"
restore_db="cmtv_drill_$(openssl rand -hex 6)"
dc exec -T postgres createdb -U cmtv "$restore_db"
dc exec -T postgres pg_restore -U cmtv -d "$restore_db" --single-transaction \
  --exit-on-error --no-owner --no-privileges < "$dump"
dc exec -T postgres psql -X -U cmtv -d "$restore_db" -v ON_ERROR_STOP=1 \
  -c 'SELECT count(*) FROM "_prisma_migrations" WHERE finished_at IS NOT NULL;'
```

Compara el historial de migraciones y los datos sintéticos restaurados con el origen. Conserva cualquier copia duradera cifrada en el destino aprobado. El volcado local y la base de ensayo tienen un ciclo de vida separado de la base de staging.

Para revertir la API, vuelve al ref o imagen previamente revisados una vez comprobada su compatibilidad con el esquema activo. Si una migración cambia esa compatibilidad, usa una corrección posterior o restaura una copia verificada en un entorno aparte antes de decidir el cambio de tráfico.

## Verificación de CI

`bash infra/dokploy/test-staging.sh` construye las imágenes, arranca un proyecto desechable con identidad aleatoria y comprueba migraciones, disponibilidad, aislamiento y restauración. Los secretos y datos de esa prueba son sintéticos y se retiran al finalizar.

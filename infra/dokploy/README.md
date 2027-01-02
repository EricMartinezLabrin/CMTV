# Staging de CMTV en Dokploy

El stack de staging corre en un proyecto propio en el VPS, con PostgreSQL, Redis y volúmenes exclusivos. La API escucha en el puerto 3000 del contenedor. PostgreSQL y Redis pertenecen únicamente a la red interna `data`. La configuración base no publica puertos en el host. El servidor local de contenido queda fuera de este stack.

## Sincronizar el servicio

1. En el VPS, agrega un servicio **Docker Compose** al proyecto de staging de CMTV. Selecciona el proveedor **GitHub**, el repositorio `EricMartinezLabrin/CMTV`, la rama revisada y la ruta `./docker-compose.yml`. Para probar el PR usa `p0-06/staging`. [Configuración Compose de Dokploy](https://docs.dokploy.com/docs/core/docker-compose)
2. En **Settings → Source**, activa **Autodeploy** con el disparador **On Push**. Pulsa **Deploy** para la primera sincronización. Los siguientes cambios en esa rama activan el despliegue. [Autodeploy de Dokploy](https://docs.dokploy.com/docs/core/auto-deploy)
3. Dokploy construye las imágenes. `init-secrets` crea las credenciales en sus volúmenes Docker la primera vez y las reutiliza cuando se vuelve a desplegar. PostgreSQL inicializa el rol de lectura, `migrate` aplica el esquema y la API arranca tras la migración. El stack arranca con la configuración del repositorio, con la pestaña **Environment** vacía. Conserva los volúmenes de credenciales junto con los de datos y protege sus respaldos. [Orden de inicio de Compose](https://docs.docker.com/compose/how-tos/startup-order/)
4. Comprueba que `cmtv-api` esté saludable en Dokploy. Si necesitas acceder por HTTPS, asocia únicamente `cmtv-api` al dominio de staging en el puerto 3000. PostgreSQL y Redis se mantienen en la red privada. [Dominios de Compose](https://docs.dokploy.com/docs/core/docker-compose/domains)

La imagen de `migrate` contiene el CLI de Prisma, su configuración y las migraciones. Docker copia estos archivos desde la etapa de construcción a una imagen de ejecución con OpenSSL. Esto reduce los datos que Docker exporta en el VPS. [Construcción multietapa](https://docs.docker.com/build/building/multi-stage/)

## Backup y restauración

En la pestaña **Backups** del servicio Compose, configura PostgreSQL con el destino de respaldo aprobado y con acceso privado. Realiza primero un respaldo de prueba y comprueba que aparece en ese destino. El respaldo de Redis no forma parte de la recuperación básica. PostgreSQL conserva el estado autoritativo. [Backups de Dokploy](https://docs.dokploy.com/docs/core/databases/backups)

Para una prueba manual, usa los comandos siguientes desde la raíz del checkout del **staging**. Usa como `CMTV_STAGING_PROJECT` el nombre exacto del proyecto Compose de staging en Dokploy y trabaja en un directorio de respaldo privado. El destino de restauración se crea vacío en la misma instancia de staging para este simulacro. Si existe, `createdb` detiene el procedimiento antes de restaurar.

```bash
set -euo pipefail
umask 077
: "${CMTV_STAGING_PROJECT:?Configura el nombre del proyecto Compose de staging}"
dc() { docker compose -p "$CMTV_STAGING_PROJECT" -f docker-compose.yml "$@"; }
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

## Verificación manual

Desde un entorno local con Docker, `bash infra/dokploy/test-staging.sh` construye las imágenes, arranca un proyecto desechable con la configuración del repositorio y vuelve a desplegar sobre los mismos volúmenes. Comprueba migración, disponibilidad, aislamiento y restauración. Los secretos y datos del ensayo se retiran al finalizar. Dokploy construye y despliega al sincronizar la rama configurada.

Las claves de acceso y MFA se guardan en el volumen persistente `postgres-app-secret`. En un stack nuevo, `init-secrets` las genera. Si ya hay datos y falta alguna clave, la inicialización se detiene para evitar reemplazar claves usadas para cifrado o sesiones. Para habilitar identidad por primera vez en un stack existente, un operador autorizado debe comprobar que no existen factores MFA cifrados y crear ambas claves de 32 bytes en formato hexadecimal en ese volumen. Conservar el volumen cifrado en los backups y restaurarlo junto con PostgreSQL.

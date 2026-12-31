# CMTV — Plan maestro de implementación

Versión 1.0 · 29 de diciembre de 2026

## Objetivo
Construir una plataforma de streaming e IPTV autorizada, con Roku como primer cliente, catálogo VOD, televisión en vivo, almacenamiento híbrido, gestión comercial y licenciamiento del reproductor. La arquitectura debe permitir crecer desde dos servidores sin reescribir el núcleo.

## Orden de lectura
1. [Decisiones y alcance](docs/01-decisiones.md): trazabilidad de las 90 preguntas.
2. [Arquitectura](docs/02-arquitectura.md): dominios, servicios, repositorio y contratos.
3. [Multimedia e IPTV](docs/03-multimedia.md): ingestión, reproducción, almacenamiento, CDN, live y grabaciones.
4. [Datos y API](docs/04-datos-api.md): modelo lógico, relaciones, rutas y reglas de concurrencia.
5. [Productos y experiencia](docs/05-productos.md): pantallas, licencias, comercio y CRM.
6. [Seguridad y cumplimiento](docs/06-seguridad.md): controles, derechos y requisitos de tiendas.
7. [Infraestructura](docs/07-infraestructura.md): Dokploy, capacidad, costos y operaciones.
8. [Roadmap ejecutable](docs/08-roadmap.md): tareas, dependencias, aceptación y entregables.
9. [Pruebas](docs/09-pruebas.md): criterios verificables y lanzamiento.
10. [Decisiones técnicas y fuentes](docs/10-adr-fuentes.md).
11. [Esquema Prisma inicial](packages/db/prisma/schema.prisma): núcleo de fase 1; ampliar siguiendo el modelo lógico.
12. [AGENTS.md](AGENTS.md): reglas de trabajo de Codex.
13. [Requisitos de publicación y laboratorio](docs/11-requisitos-publicacion.md): evidencia de derechos, políticas por canal, CDN y fixtures.

## Cómo comenzar

Desde la raíz de un clon de CMTV, usa Node.js **24.24.0** y pnpm **12.30.1**. Con [nvm](https://github.com/nvm-sh/nvm) puedes instalar y activar Node desde `.nvmrc`.

```bash
nvm install
nvm use
npm install --global pnpm@12.30.1
pnpm install --frozen-lockfile
pnpm lint
pnpm typecheck
pnpm test
pnpm build
```

Turborepo ejecuta los scripts de los paquetes del workspace. El paquete inicial `@cmtv/testkit` verifica TypeScript estricto, resolución ESM y compilación de una muestra de prueba, con salida en `packages/testkit/dist/`. Estos comandos se ejecutan localmente sin servicios, credenciales ni dispositivos externos.

Consulta [el estado de implementación](PROGRESS.md) antes de iniciar otra tarea del [roadmap](docs/08-roadmap.md).

## PostgreSQL y Redis en desarrollo

Con Docker y el complemento Compose, copia `.env.example` a `.env` si aún no existe. Genera una contraseña local y configura `POSTGRES_PASSWORD` y `DATABASE_URL`. El formato de la URL es `postgresql://cmtv:<contraseña-codificada-en-URL>@127.0.0.1:5432/cmtv_dev`. El archivo `.env` se ignora en Git.

```bash
docker compose -f compose.dev.yml up -d --wait
pnpm --filter @cmtv/db db:validate
pnpm build
pnpm --filter @cmtv/db db:migrate
pnpm --filter @cmtv/db db:seed
```

Los puertos se publican en loopback. Si alguno está ocupado, define `POSTGRES_PORT` o `REDIS_PORT` en `.env` y ajusta la URL correspondiente. El seed agrega un tenant, un plan inactivo y un título sin publicar. Se limita a bases locales de desarrollo y prueba y puede repetirse sin duplicar filas. Para detener los servicios y conservar sus volúmenes, usa `docker compose -f compose.dev.yml down`.

`pnpm test:db` arranca un proyecto Compose desechable con puertos y volúmenes propios. Aplica las migraciones desde cero, restaura un snapshot sintético del esquema base para probar su actualización y comprueba las restricciones con PostgreSQL real. Ejecuta la prueba bajo demanda en un entorno con Docker.

## API de desarrollo

Con PostgreSQL migrado y Redis disponibles, ejecuta `pnpm build` y después `node --env-file=.env apps/api/dist/server.js` desde la raíz. La API escucha en `127.0.0.1:3000` por defecto. Puedes configurar `API_HOST` y `API_PORT`. Las peticiones `GET /v1/health/live` y `GET /v1/health/ready` comprueban el proceso HTTP y la disponibilidad del esquema de PostgreSQL y Redis, respectivamente.

El [contrato OpenAPI v1](packages/contracts/openapi/v1.json) se genera con `pnpm --filter @cmtv/contracts build` seguido de `pnpm --filter @cmtv/contracts openapi:generate`. El cliente `CmtvClient` de `@cmtv/sdk` implementa ambas operaciones y usa los mismos esquemas de respuesta.

Para habilitar los endpoints de identidad, configura `AUTH_ACCESS_KEY_FILE` y `AUTH_MFA_KEY_FILE` con rutas absolutas a archivos privados y distintos, cada uno con 32 bytes codificados como 64 caracteres hexadecimales. Ejecuta la migración antes de iniciar la API. Si la API está detrás de un proxy, define `AUTH_TRUST_PROXY` con la IP exacta del proxy de confianza para que el límite de intentos distinga clientes.

El aprovisionamiento local requiere una base migrada y un operador autorizado. La contraseña se proporciona por entrada estándar. En Bash, `read -rs clave` permite escribirla sin eco y después `printf '%s' "$clave" | node --env-file=.env apps/api/dist/provision.js usuario` crea la identidad. Ejecuta `unset clave` al terminar. Añade `--mfa` para enrolar un autenticador. El comando muestra una sola vez el URI TOTP y los códigos de recuperación. Conserva esa salida en un lugar privado. La asignación administrativa de membresías y permisos corresponde a F1-02.

El [manual de staging](infra/dokploy/README.md) describe el stack aislado, el autodespliegue en Dokploy y el ensayo manual de backup y restauración.

## Límites y bloqueantes
- No se ha inspeccionado el VPS, el modelo exacto de CPU, la capacidad real de disco ni la disponibilidad pública del servidor local.
- No se han adquirido derechos audiovisuales, licencia comercial TMDB ni aprobación de Roku. Un login o aceptación de términos no concede derechos de terceros. Las listas aportadas por usuarios externos son privadas; no se utilizan como fuente de ingestión sin autorización independiente verificable.
- El esquema inicial y sus migraciones corresponden al entorno de desarrollo. El procedimiento de staging se valida en P0-06.
- La API expone salud, disponibilidad e identidad. Los endpoints de catálogo, reproducción y gestión comercial se incorporan en sus tareas de fase 1.

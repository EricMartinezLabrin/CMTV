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

Turborepo ejecuta los scripts de los paquetes del workspace. El paquete inicial `@cmtv/testkit` verifica TypeScript estricto, resolución ESM y compilación de una muestra de prueba, con salida en `packages/testkit/dist/`. Estos comandos funcionan sin servicios, credenciales ni dispositivos externos. El workflow `CI` ejecuta los mismos comandos al abrir o actualizar un pull request.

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

`pnpm test:db` arranca un proyecto Compose desechable con puertos y volúmenes propios. Aplica las migraciones desde cero, restaura un snapshot sintético del esquema base para probar su actualización y comprueba las restricciones con PostgreSQL real. GitHub Actions ejecuta la misma prueba.

## Límites y bloqueantes
- El [inventario de infraestructura](docs/07-infraestructura.md#inventario-de-p0-02) recoge los datos verificados del servidor local y las comprobaciones pendientes de OVH y conectividad.
- No se han adquirido derechos audiovisuales, licencia comercial TMDB ni aprobación de Roku. Un login o aceptación de términos no concede derechos de terceros. Las listas aportadas por usuarios externos son privadas; no se utilizan como fuente de ingestión sin autorización independiente verificable.
- El esquema inicial y sus migraciones corresponden al entorno de desarrollo. El procedimiento de staging se valida en P0-06.
- La aplicación Roku, el backend y el resto de los componentes aún no están implementados. Los umbrales y estimaciones son propuestas de arranque, sujetas a mediciones.

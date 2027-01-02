# CMTV — Estado de implementación

| Tarea | Estado | Evidencia | Bloqueante |
|---|---|---|---|
| P0-01 | Completada | Clon limpio verificado y [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52616032483) en el [PR #1](https://github.com/EricMartinezLabrin/CMTV/pull/1) | — |
| P0-02 | Pendiente | Inventario y mediciones en nodos reales | Datos de acceso al VPS OVH y al servidor local pendientes |
| P0-03 | Completada | Pruebas locales y [CI con Compose verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52639686608) en el [PR #2](https://github.com/EricMartinezLabrin/CMTV/pull/2) | — |
| P0-04 | Completada | Matriz, fixtures y [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52651684578) en el [PR #3](https://github.com/EricMartinezLabrin/CMTV/pull/3) | — |
| P0-05 | Completada | [PR #6 fusionado](https://github.com/EricMartinezLabrin/CMTV/pull/6) en `8f62a88` con [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52924949282) | — |
| P0-06 | En revisión | Configuración de [PR #7](https://github.com/EricMartinezLabrin/CMTV/pull/7) y nueva imagen del migrador verificadas en Docker local | Dokploy arrancó con imágenes existentes. Pendiente verificar un despliegue que construya imágenes nuevas tras el error de cuota en `/tmp`. |
| F1-01 | Completada | [PR #8](https://github.com/EricMartinezLabrin/CMTV/pull/8) y [PR #10](https://github.com/EricMartinezLabrin/CMTV/pull/10) fusionados. Inicio de sesión verificado en desarrollo. | — |

## P0-01

- P0-01 empieza sin dependencias previas. La base documental publicada está en `b418636` y la implementación en `2725ce9`, rama `p0-01/fundaciones`. Los commits locales `312cb30` y `48019b2` se conservan como evidencia de la verificación previa.
- El alcance cubre Git, pnpm y Turborepo, versiones fijadas, TypeScript estricto y los comandos de calidad. Incluye `.github/workflows/ci.yml`, guías locales para las siete apps de la arquitectura, la prueba de herramientas en `packages/testkit`, README y ADR 016.
- El 29 de diciembre de 2026, un clon local nuevo con Node.js 24.24.0, pnpm 12.30.1 y un almacén vacío ejecutó `pnpm install --frozen-lockfile`, `pnpm lint`, `pnpm typecheck`, `pnpm test` (1 prueba) y `pnpm build` correctamente. Node cargó la salida ESM compilada y el clon conservó el lockfile intacto.
- En el clon temporal, ESLint rechazó una variable sin uso, `typecheck` y `build` rechazaron un parámetro con `any` implícito, y el build fallido no emitió el archivo inválido. La instalación congelada rechazó un manifiesto con una versión distinta del lockfile.
- `actionlint` 1.7.12 validó el workflow sin errores. El runner Ubuntu 24.04 de [CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52616032483) verificó la instalación congelada, lint, typecheck, Vitest y build en el PR #1.
- P0-01 solo incorpora herramientas y documentación. Las migraciones, el contrato OpenAPI y las pruebas de Roku corresponden a las tareas que introduzcan esos cambios.

## P0-03

El alcance incluye Compose de desarrollo, Prisma en `packages/db`, migraciones revisadas, seed sintético, pruebas de integración y su ejecución en CI. La aceptación exige aplicar las migraciones desde cero y sobre un snapshot sintético, con aislamiento de las bases y sin credenciales versionadas.

- P0-01 quedó completada en `c2fd396`. P0-02 conserva su estado pendiente hasta recibir los datos de acceso.
- ADR 017 registra PostgreSQL 18.7, Redis 8.2.13 y Prisma 7.10.1. Las migraciones `20261229000100_init` y `20261229000200_integrity` materializan el modelo original y añaden integridad y fechas UTC.
- El 29 de diciembre de 2026 pasaron la instalación congelada, lint, typecheck, Vitest (12 pruebas unitarias) y build. Prisma validó el esquema y `migrate diff` confirmó que coincide con la base migrada.
- Una instancia temporal PostgreSQL 18.7 pasó las dos aplicaciones de migraciones y del seed, la restauración y actualización del snapshot y las siete pruebas de integración. El snapshot conservó el importe de unidades menores superior a `Number.MAX_SAFE_INTEGER` y la fecha UTC. La instancia se ejecutó fuera de Docker porque la sesión no tiene acceso a su socket local.

- La implementación está en `c69ea0a`, rama `p0-03/base-datos`. GitHub Actions pasó la instalación congelada, lint, typecheck, Vitest, build y `pnpm test:db` con las imágenes de Compose. [Ejecución de CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52639686608)

## P0-04

El alcance incluye una matriz de derechos, Roku, TMDB y CDN en `docs/11-requisitos-publicacion.md`, flags por canal de distribución en `packages/config` y muestras de laboratorio en `packages/testkit`. La aceptación exige requisitos y bloqueantes trazables, flags restrictivos por defecto y fixtures reproducibles con pruebas. La dependencia P0-01 está satisfecha.

- El 30 de diciembre de 2026 se revisaron los requisitos oficiales. La matriz y ADR 018 documentan la evidencia que aún falta para derechos, certificación, TMDB y CDN comercial. Las aprobaciones externas siguen como condiciones de lanzamiento.
- Pasaron `pnpm install --frozen-lockfile`, lint, typecheck, Vitest (29 pruebas, 17 de flags) y build. Node cargó el módulo ESM compilado.
- FFmpeg y FFprobe verificaron el MP4 H.264/AAC estéreo silencioso, la playlist HLS con dos segmentos de cuatro segundos y su decodificación. Se comprobó la correspondencia de canal y las horas UTC del XMLTV. La reproducción en Roku físico corresponde a la fase de implementación del cliente.

- La implementación está en `bcb84ed`, rama `p0-04/politicas-de-publicacion`. GitHub Actions pasó la instalación congelada, lint, typecheck, Vitest, build y la integración PostgreSQL/Redis. [Ejecución de CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52651684578)

## P0-05

La dependencia P0-03 está fusionada. El alcance cubre `apps/api`, los contratos y SDK de TypeScript y el outbox de `packages/db`. La aceptación exige un contrato `/v1` válido, comprobaciones de salud y errores, y deduplicación de un evento entregado más de una vez.

- La API inicia con Express, valida configuración y genera identificadores de solicitud y registros JSON. El SDK consume los esquemas compartidos. La migración `20261231000100_outbox_correlation` agrega la correlación sin modificar los eventos anteriores ni sus recibos.
- El 31 de diciembre de 2026 pasaron la instalación congelada, lint, typecheck, build, las 35 pruebas unitarias y la validación Prisma y OpenAPI. El proceso compilado devolvió liveness 200 y readiness 503 con servicios inaccesibles, y terminó correctamente con SIGTERM.
- La [CI del commit `8cb46ff`](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52924559251) pasó las migraciones desde cero y sobre un snapshot, el diff con el esquema Prisma y la integración con PostgreSQL y Redis. La integración verificó reversión de negocio, reintento de publicación, deduplicación concurrente, aislamiento por consumidor y disponibilidad de la API. El ADR 021 documenta la integración con futuros workers.

## P0-06

El alcance cubre `docker-compose.yml`, `infra/docker` e `infra/dokploy`. P0-05 está fusionada. Se toma como entrada la ruta verificada en P0-02 y la decisión del propietario de mantener el VPS como único punto público y reservar el servidor local para almacenamiento privado. El propietario sincronizará el proyecto en Dokploy. El repositorio debe iniciar el stack y conservar credenciales y datos entre despliegues.

- Pasaron la instalación congelada, lint, typecheck, `pnpm test`, build, empaquetado de producción y validación local de Docker Compose. La [CI del commit `e8ccece`](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52927034308) levantó el stack desechable, construyó ambas imágenes y verificó la migración, los reinicios de disponibilidad, los permisos de la API y el aislamiento de PostgreSQL y Redis. El backup superó la comprobación SHA-256. La copia restaurada conservó el registro de prueba y el historial de migraciones.
- La [CI del commit `58e58fd`](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52929914779) validó el primer arranque desde el repositorio, el redespliegue sobre los mismos volúmenes y la restauración con datos conservados. La comprobación local verificó que las credenciales se reutilizan y que la inicialización se detiene ante un volumen de credenciales ausente con datos existentes. La primera sincronización en Dokploy queda a cargo del propietario.
- A petición del propietario se retira el workflow automático de GitHub Actions del PR. Se conservan las pruebas locales y los scripts del ensayo manual de staging. Dokploy sigue a cargo del autodespliegue.
- El 31 de diciembre de 2026, Dokploy marcó como fallido el primer despliegue. El registro terminó al exportar la imagen de migración, después de exportar la API, sin un mensaje de causa. La corrección separa el entorno de compilación de la imagen final de Prisma. En el ensayo local la imagen final pesó 145 MB y se exportó en 18,5 s. Pasaron el arranque, la migración, el redespliegue, la restauración, lint, typecheck, tests y build. La comprobación final queda en el próximo despliegue de Dokploy.

## F1-01

Depende de P0-05, ya fusionada. Implementa las rutas de identidad y el aprovisionamiento en `apps/api`, los contratos en `packages/contracts` y la migración aditiva en `packages/db`. La aceptación requiere probar login uniforme, revocación ante reutilización, MFA y restablecimiento con auditoría y alcance por tenant.

- El 31 de diciembre de 2026 pasaron la instalación congelada, lint, typecheck, build y 35 pruebas unitarias, incluida la validación de OpenAPI. Se verificó Argon2id dentro del paquete de producción.
- `pnpm test:db` pasó 16 pruebas de integración en contenedores desechables con PostgreSQL 18.7 y Redis 8.2.13. La API probó los flujos con el rol restringido `cmtv_app`: aprovisionamiento, login uniforme, TOTP y recuperación de un uso, revocación por reutilización concurrente, restablecimiento aislado por tenant y auditoría.
- La migración `20261231000200_identity` pasó desde cero y sobre un snapshot. Prisma comprobó la coincidencia del esquema. El ADR 023 documenta cómo activar identidad con archivos privados. El [PR #8](https://github.com/EricMartinezLabrin/CMTV/pull/8) contiene el commit probado `03cae76`.

- El 31 de diciembre de 2026 se integró `main` (`4ab3298`) en el PR #8 (`2f1022f`). Pasaron localmente la instalación con lockfile congelado, lint, typecheck, build, 35 pruebas unitarias y la regeneración de OpenAPI sin diferencias. La repetición de `pnpm test:db` pasó sus 16 pruebas, verificó la migración desde cero y desde un snapshot y confirmó que Prisma coincide con el esquema aplicado. En la primera ejecución, una prueba de MFA superó el tiempo máximo durante la construcción de imágenes en paralelo. Pasó al repetir la suite después de la construcción, con el mismo código y el mismo límite.
- `bash infra/dokploy/test-staging.sh` pasó en un stack Docker local desechable. Verificó la construcción de imágenes, la migración, el arranque, las redes privadas, el redespliegue y la restauración del backup. Se comprobó Argon2id en la imagen final de la API. El PR sigue pendiente de fusión.

Estados: pendiente, en progreso, bloqueada, en revisión, completada. Registrar fecha, commit/PR, comandos de prueba y resultados, cambios de decisión, migraciones, notas de despliegue y próximos pasos.

- F1-01, configuración de identidad en desarrollo: el despliegue incorpora claves persistentes para acceso y MFA. Si hay datos y falta alguna clave, el arranque se detiene hasta recuperarla. El 2 de enero de 2027 Dokploy desplegó el PR #10 con la API saludable y las claves configuradas. Una identidad sintética inició sesión y fue retirada junto con su sesión.

# 10 — ADR iniciales, fuentes y pendientes

## ADR propuestas (aceptar/revisar al implementar)
| ADR | Decisión | Motivo / alternativa |
|---|---|---|
| 001 | Control plane modular + media workers | evitar microservicios prematuros; escalar media independientemente |
| 002 | PostgreSQL + Prisma, Redis no autoritativo | transacciones y ledger; Sequelize descartado por usuario |
| 003 | Una maestra y variantes ABR bajo demanda | HDD limitado; evita generar 4 perfiles siempre |
| 004 | HLS H.264/AAC base, TS inicial | compatibilidad Roku; evaluar fMP4/HEVC por dispositivo |
| 005 | Lease atómico DB + TTL media | límite estricto sin expulsar; Redis como acelerador |
| 006 | Storage port y réplica verificada | multi-S3/local, evitar pérdida por migración |
| 007 | URLs propias y edge auth | no exponer origen, proteger incluso caché hit |
| 008 | Live proxy compartido autorizado | evitar reconexión innecesaria; límites por canal/origen |
| 009 | Fuente externa privada separada de ingestión | derechos, privacidad, no reutilización de credenciales |
| 010 | Dokploy dueño del deploy | agente solo capacidad y acciones aprobadas |
| 011 | Ledger de créditos y outbox | idempotencia y no doble ingreso |
| 012 | Licencia B2B dominio verificado | decisión Q19, no confiar sufijo ni login |
| 013 | Tiendas mediante feature flags | modelo de cobro/pairing/ads depende de política |
| 014 | IA limitada a tres usos | Q86, no IA de soporte/finanzas/subtítulos |
| 015 | Meilisearch autohospedado | búsqueda rápida; activar cuando RAM suficiente |

## ADR 016 — Herramientas del monorepo

Aceptada en P0-01. Node.js 24.24.0 LTS y pnpm 12.30.1 fijados en el repositorio. Turborepo ejecuta y almacena en caché las tareas de los paquetes de `apps/*`, `services/*` y `packages/*`. La base TypeScript usa `strict` y resolución `NodeNext` para paquetes ESM de Node. ESLint y Vitest se ejecutan a través del workspace. Las versiones directas se fijan en los manifiestos y las transitivas se registran en `pnpm-lock.yaml`.

La configuración inicial incluía un workflow de GitHub Actions con los mismos scripts. P0-06 cambia su ejecución a verificación manual local, según ADR 022.

## ADR 017 — Migraciones y base de desarrollo

Aceptada en P0-03 como implementación de ADR 002. Las imágenes de desarrollo fijan PostgreSQL 18.7 y Redis 8.2.13. `@cmtv/db` usa Prisma 7.10.1 con `PrismaPg` para conservar el flujo `prisma migrate deploy` de la arquitectura. La CLI y el cliente se fijan juntos. Los scripts de instalación de dependencias se autorizan por paquete y versión en pnpm. El cliente TypeScript se genera como tarea explícita del workspace.

La primera migración materializa el modelo original. La segunda aplica las restricciones SQL y convierte sus fechas sin zona a `timestamptz(3)`, interpretando los valores anteriores como UTC. Los activos previos vinculados a títulos reciben el discriminador de película y PostgreSQL valida la referencia durante el cambio. La actualización de integridad es transaccional. Si un snapshot viola una restricción, se corrigen los datos con una migración revisada antes de reintentar.

El proyecto Compose de integración restaura un snapshot de laboratorio y verifica la actualización con PostgreSQL real. Redis se usa como servicio auxiliar y mantiene su propia persistencia de desarrollo.

## ADR 018 — Activación por canal y evidencia de publicación

Aceptada en P0-04 como implementación de ADR 013. La [matriz de requisitos](11-requisitos-publicacion.md) mantiene por separado las políticas del laboratorio, beta de Roku, tienda de Roku y web. Una función se activa con un flag explícito y evidencia vigente para su canal. Los canales desconocidos y las funciones ausentes de la matriz quedan desactivados. El servidor verifica también la autorización del recurso solicitado.

La primera beta usa material sintético propio. Los pagos en Roku, el proveedor externo en tienda, los anuncios, TMDB comercial, marca blanca y la CDN comercial dependen de las evidencias descritas en la matriz. La CDN para HLS propio se elige después de validar contrato, presupuesto, origen privado y autorización con caché caliente.

## ADR 021 — Contrato HTTP y outbox transaccional

P0-05 adopta Express 5.3.0 para HTTP, Zod 4.6.7 para validación y generación de esquemas OpenAPI 3.1 e ioredis 6.2.0 para comprobar Redis. `packages/contracts` comparte los esquemas entre el servidor, el documento versionado y el SDK. Readiness comprueba la estructura de PostgreSQL necesaria para esta fase y la disponibilidad de Redis con un plazo acotado. Los registros HTTP incluyen únicamente el UUID generado por el servidor, el estado, el tipo de evento y la duración cuando aplica.

La aplicación puede agregar un evento a su transacción de negocio mediante `appendOutboxEvent`. El publicador usa `publishNextEvent` fuera del proceso HTTP y confirma la entrega antes de marcar el evento. PostgreSQL bloquea la fila seleccionada para que dos publicadores concurrentes procesen filas distintas. Si falla el transporte o la confirmación local, una entrega puede repetirse. `consumeEvent` registra un recibo por consumidor y evento en la misma transacción que el efecto para permitir reintentos sin duplicarlo. Los registros anteriores sin correlación conservan compatibilidad usando el ID del evento. La conexión con una cola y el ciclo de reintentos corresponden al worker que incorpore un consumidor de negocio.

Referencias de implementación. [Express](https://expressjs.com/en/guide/error-handling.html), [Zod JSON Schema](https://zod.dev/json-schema), [ioredis](https://github.com/redis/ioredis), [Prisma PostgreSQL](https://www.prisma.io/docs/orm/v7/core-concepts/supported-databases/postgresql).

## ADR 022 — Staging aislado en Dokploy

P0-06 define un servicio Docker Compose en el VPS con instancias y volúmenes exclusivos de staging. PostgreSQL, Redis y el migrador comparten una red interna. Solo la API puede recibir un dominio de Dokploy y accede a PostgreSQL con un rol de lectura para las comprobaciones de P0-05. Un servicio sin red genera las credenciales la primera vez y las guarda en volúmenes separados. Los servicios montan en modo de solo lectura las credenciales que les corresponden. El migrador usa una imagen separada y aplica las migraciones antes de levantar la API. Dokploy gestiona el autodespliegue desde la rama seleccionada. El servidor local de contenido queda fuera de este despliegue.

Por decisión del propietario, GitHub aloja el código y los PR. Las pruebas se lanzan manualmente y Dokploy construye y despliega desde la rama configurada. La prueba de staging usa un proyecto desechable, verifica el comportamiento al caer Redis y restaura un backup PostgreSQL en otra base del mismo servidor de ensayo. El [procedimiento de staging](../infra/dokploy/README.md) describe la verificación, el despliegue y el rollback.

## ADR 023 — Identidad y sesiones

F1-01 usa Argon2id con 19 MiB, dos iteraciones y un hilo como configuración inicial. La API devuelve el mismo error para contraseñas incorrectas, usuarios inexistentes y administradores sin MFA enrolado. Los límites por IP y por usuario o reto dentro de esa IP usan contadores de cinco minutos en PostgreSQL. El proxy de confianza se configura por IP explícita.

Los JWT de acceso duran diez minutos. La API valida emisor, audiencia y algoritmo y comprueba en PostgreSQL que la familia siga activa. El refresh es aleatorio, se guarda por hash y rota con una caducidad de familia de 30 días. El bloqueo transaccional por usuario serializa rotaciones, consumo de retos y revocaciones. Si un refresh ya consumido vuelve a presentarse, se revoca la familia antes de rechazar la solicitud. Los clientes deben serializar su renovación para evitar revocar una sesión válida por dos peticiones simultáneas.

Administradores y cuentas enroladas completan TOTP o un código de recuperación de uso único. El secreto TOTP se cifra con JWE y una clave distinta de la firma de JWT. El consumo del reto, del paso TOTP o del código de recuperación, y la emisión de sesión ocurren en la misma transacción. El restablecimiento manual exige que un vendedor o administrador del tenant tenga `account.reset` y confirme la verificación de identidad. Cierra las sesiones previas y emite una credencial de 15 minutos para establecer una contraseña. El procedimiento devuelve el código solo al operador autorizado y el registro de auditoría conserva identificadores y resultado.

Las claves se suministran mediante archivos privados. En Dokploy, monta los dos archivos mediante el mecanismo de secretos de la instancia y define `AUTH_ACCESS_KEY_FILE` y `AUTH_MFA_KEY_FILE` con sus rutas dentro de la API. La API conserva sus comprobaciones de salud cuando esos archivos aún no están configurados. El alcance de roles y membresías, el seed de superadmin y los portales que usarán cookies quedan en sus respectivas tareas. [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [jose](https://github.com/panva/jose), [OTPAuth](https://www.npmjs.com/package/otpauth).

## Fuentes oficiales consultadas el 29 de diciembre de 2026
- Roku, especificaciones multimedia: https://developer.roku.com/dev/docs/media — HLS, variantes alineadas, AAC estéreo de respaldo y compatibilidad de códec.
- Roku, criterios certificación: https://developer.roku.com/dev/docs/certification — rendimiento, dispositivos y cumplimiento de tienda.
- Roku, monetización: https://developer.roku.com/dev/docs/monetization-in-developer-dashboard — requisitos Roku Pay y on-device para aplicaciones aplicables; no asumir aprobación de transferencia externa.
- Roku, anuncios: https://developer.roku.com/dev/docs/video-advertisements — requisitos de publicidad y distribución.
- TMDB, FAQ: https://developer.themoviedb.org/docs/faq — licencia comercial y atribución; solicitar autorización antes de uso con ingresos.
- Backblaze, tarifas: https://www.backblaze.com/cloud-storage/pricing — USD 6.95/TB/30 días, 3× egress promedio y socios elegibles.
- Backblaze, estructura de tarifas: https://help.backblaze.com/hc/en-us/articles/217667478-Understanding-B2-Pricing-Structure — clases A/B/C gratuitas según modalidad, D puede cobrarse.
- Dokploy, servidores remotos: https://docs.dokploy.com/docs/core/remote-servers — deploy remoto separado del servidor UI.
- Dokploy, despliegue: https://docs.dokploy.com/docs/core/deployment-options — opciones de nodos y build servers.

Volver a verificar antes de implementar o certificar; las políticas y tarifas cambian. No se verificaron versiones específicas de librerías ni compatibilidad individual de proveedores: seleccionar en P0, fijar versiones y pruebas reales.

## Pendientes sin nueva entrevista (resolver en P0 o fase correspondiente)
- CPU/RAM/disco del VPS, modelo exacto i7, soporte QSV, SO, IP pública/CGNAT, disponibilidad y capacidad sostenida.
- Derechos y alcance contractual por fuente, TMDB comercial, certificación Roku y factibilidad de pagos manuales/externos; política adulta por tienda.
- Selección inicial del CDN y precio/contrato de video; presupuesto real B2, CDN, energía, backups y proveedores.
- Dominios CMTV, identidad visual/logo, credenciales y servicios email/push; país legal y condiciones fiscales.
- Método de cobro específico de premium/B2B, política lifetime, reparto de anuncios, catálogo y precios reales, tarifas y comisiones; solo Stripe/MP créditos están confirmados.
- Q37: aprovisionamiento automático fue inferido ante respuesta fuera de opciones; validar antes de gasto o acceso remoto.
- Prioridad entre plataformas posteriores a Roku, hardware real de pruebas y disponibilidad de cuentas de desarrollador.
- Concretar los endpoints y las entidades de fases futuras en sus respectivas tareas.

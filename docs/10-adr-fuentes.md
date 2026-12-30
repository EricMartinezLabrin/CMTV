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

GitHub Actions usa los mismos scripts que el desarrollo local y exige instalación congelada. El workflow tiene permiso de lectura y las acciones se fijan por commit.

## ADR 017 — Migraciones y base de desarrollo

Aceptada en P0-03 como implementación de ADR 002. Las imágenes de desarrollo fijan PostgreSQL 18.7 y Redis 8.2.13. `@cmtv/db` usa Prisma 7.10.1 con `PrismaPg` para conservar el flujo `prisma migrate deploy` de la arquitectura. La CLI y el cliente se fijan juntos. Los scripts de instalación de dependencias se autorizan por paquete y versión en pnpm. El cliente TypeScript se genera como tarea explícita del workspace.

La primera migración materializa el modelo original. La segunda aplica las restricciones SQL y convierte sus fechas sin zona a `timestamptz(3)`, interpretando los valores anteriores como UTC. Los activos previos vinculados a títulos reciben el discriminador de película y PostgreSQL valida la referencia durante el cambio. La actualización de integridad es transaccional. Si un snapshot viola una restricción, se corrigen los datos con una migración revisada antes de reintentar.

El proyecto Compose de integración restaura un snapshot de laboratorio y verifica la actualización con PostgreSQL real. Redis se usa como servicio auxiliar y mantiene su propia persistencia de desarrollo.

## ADR 018 — Activación por canal y evidencia de publicación

Aceptada en P0-04 como implementación de ADR 013. La [matriz de requisitos](11-requisitos-publicacion.md) mantiene por separado las políticas del laboratorio, beta de Roku, tienda de Roku y web. Una función se activa con un flag explícito y evidencia vigente para su canal. Los canales desconocidos y las funciones ausentes de la matriz quedan desactivados. El servidor verifica también la autorización del recurso solicitado.

La primera beta usa material sintético propio. Los pagos en Roku, el proveedor externo en tienda, los anuncios, TMDB comercial, marca blanca y la CDN comercial dependen de las evidencias descritas en la matriz. La CDN para HLS propio se elige después de validar contrato, presupuesto, origen privado y autorización con caché caliente.

## ADR 020 — Colocación inicial entre OVH y el servidor local

Propuesta de P0-02. Mantener el plano de control en OVH sujeto a su inventario y a las reservas de RAM y disco para los servicios existentes. La decisión sobre ubicar PostgreSQL y Redis en OVH requiere medir esos recursos y la red privada entre nodos. Conservar el plano de medios en el servidor local y permitir, como máximo inicial, una transcodificación VOD simultánea. Activar QSV después de validar codificación y decodificación con un fixture propio y el driver del equipo.

Dimensionar los volúmenes por el espacio disponible del filesystem y reservar espacio para sistema, datos temporales y salidas. Una ampliación de LVM requiere un cambio operativo propio. Conservar el origen de medios en red privada hasta verificar conectividad y capacidad. La colocación definitiva requiere cerrar las comprobaciones pendientes del [inventario](07-infraestructura.md#inventario-de-p0-02).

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
- CPU/RAM/disco/SO del VPS, prueba QSV, IP pública/CGNAT, disponibilidad y capacidad sostenida.
- Derechos y alcance contractual por fuente, TMDB comercial, certificación Roku y factibilidad de pagos manuales/externos; política adulta por tienda.
- Selección inicial del CDN y precio/contrato de video; presupuesto real B2, CDN, energía, backups y proveedores.
- Dominios CMTV, identidad visual/logo, credenciales y servicios email/push; país legal y condiciones fiscales.
- Método de cobro específico de premium/B2B, política lifetime, reparto de anuncios, catálogo y precios reales, tarifas y comisiones; solo Stripe/MP créditos están confirmados.
- Q37: aprovisionamiento automático fue inferido ante respuesta fuera de opciones; validar antes de gasto o acceso remoto.
- Prioridad entre plataformas posteriores a Roku, hardware real de pruebas y disponibilidad de cuentas de desarrollador.
- Concretar los endpoints y las entidades de fases futuras en sus respectivas tareas.

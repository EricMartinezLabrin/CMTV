# 02 — Arquitectura y monorepo

## Principios
Separar control plane (identidad, derechos, catálogo, comercio) del media plane (bytes, transcodificación, origen, CDN). PostgreSQL es fuente de verdad; Redis acelera y coordina, no es ledger. La API es stateless salvo dependencias; ningún video atraviesa Express por defecto. Workers se conectan por red privada; no exponer Redis, PostgreSQL, MinIO ni interfaces de administración. Usar contratos versionados e idempotencia para reintentos; el sistema admite despliegue de cada servicio de forma independiente.

```mermaid
flowchart TD
  R[Roku y futuros clientes] --> A[API /v1]
  W[Admin / Partners / Play / Website / Clientes] --> A
  A --> P[(PostgreSQL)]
  A --> Q[(Redis / BullMQ)]
  A --> S[Search]
  A --> G[Playback gateway]
  R --> G
  G --> C[CDN comerciales o propios]
  C --> O[Orígenes S3 / B2 / NAS]
  G --> L[Live gateway]
  L --> U[Fuentes autorizadas]
  Q --> I[Ingest worker]
  I --> T[Transcode worker]
  T --> O
  Q --> M[Storage worker]
  Q --> N[Notification worker]
  N --> E[Evolution API / correo / push]
  Q --> K[Analytics worker]
  A --> H[Node control]
  H --> D[Agentes de infraestructura]
```

## Estructura propuesta
```text
cmtv/
  apps/
    api/                  Express, control plane
    admin/                Next.js
    partners/             Next.js
    play/                 Next.js
    website/              Next.js
    customers/            Next.js
    roku/                 manifest, source, components, images, locale
  services/
    ingest-worker/        conectores y descarga autorizada
    transcode-worker/     FFmpeg/ffprobe, ensamblado y validación
    storage-worker/       replicación, migración, reparación
    live-gateway/         sesiones de origen y grabación
    media-gateway/        autorización y delivery
    notification-worker/  email, WhatsApp, push
    analytics-worker/     agregaciones y reconciliación
    node-agent/           inventario, capacidad, heartbeat
  packages/
    db/                   prisma/schema.prisma y migrations
    contracts/            DTO, validaciones, eventos, OpenAPI
    auth/                 políticas y tokens
    sdk/                  cliente API TS
    config/               tipos y reglas
    observability/        logs, métricas, traces
    ui/                   componentes web compartidos
    i18n/                 ES/EN
    testkit/              fixtures sintéticos
  infra/
    docker/               imágenes multi-stage
    dokploy/              Compose por servicio y entorno
    monitoring/           alertas y dashboards
    scripts/              backup, restore, checks
  docs/                   ADR, OpenAPI, runbooks
  AGENTS.md
  PROGRESS.md
  pnpm-workspace.yaml
  turbo.json
```

## Módulos centrales
| Dominio | Responsabilidad | Dependencias lógicas |
|---|---|---|
| Identity | cuentas, roles, dispositivos, tokens, pairing | audit, tenant |
| Tenancy | revendedores, marca, dominios, permisos | identity |
| Entitlements | planes, suscripciones, límites, add-ons, perfiles | commerce, identity |
| Catalog | títulos, temporadas, episodios, canales, EPG, colecciones | rights, search |
| Rights | derechos, alcance, vigencia, territorio, evidencia | audit |
| Providers | configuración de conectores, salud y fuentes | rights, secrets |
| Media | assets, rendiciones, objetos, ubicaciones | catalog, storage |
| Playback | autorización, leases, ruta, QoE | entitlement, media, rights |
| Storage | ubicaciones, réplicas, presupuestos, pinning | media, infra |
| Commerce | ventas manuales, créditos, tarifas, cobros B2B | tenant, audit |
| Licensing | player premium, dominio, licencias offline | identity, commerce |
| Ads | campañas, inventario, frecuencia, métricas | entitlement, licensing |
| CRM | leads, notas, embudos, comisiones, promociones | commerce, notifications |
| Support | tickets y conversaciones autorizadas por WhatsApp | identity, tenant |
| Infrastructure | nodos, roles, capacidad, despliegue permitido | config, audit |
| Analytics | QoE, popularidad, finanzas, métricas | eventos de dominios |
| Notifications | preferencias, plantillas, entregas | outbox |
| Configuration | versión, jerarquía y validación de reglas | audit |

Cada módulo expone puertos de aplicación y eventos; no permitir que un módulo actualice directamente las tablas de otro sin caso de uso documentado. Separar recursos tenant-scoped de catálogo global; el catálogo global solo se filtra por derechos y oferta de cada tenant.

## Contratos asincrónicos
Eventos `catalog.title.published.v1`, `asset.ingest.requested.v1`, `asset.ready.v1`, `playback.started.v1`, `playback.ended.v1`, `subscription.expiring.v1`, `subscription.renewed.v1`, `payment.confirmed.v1`, `budget.threshold.v1`, `node.unhealthy.v1`, `request.fulfilled.v1`. Envelope: eventId UUID, schemaVersion, occurredAt UTC, correlationId, tenantId si aplica, payload mínimo; no secretos. Outbox en misma transacción que el cambio de negocio. Worker publica y marca; consumidor guarda dedup por eventId. Eventos duplicados se esperan. Redis/BullMQ con persistencia, dead-letter lógica, reintento exponencial con jitter, cancelación cooperativa y límites de duración. No asumir exactly-once.

## Colas
| Cola | Clave de idempotencia | Concurrencia inicial | Política |
|---|---|---:|---|
| provider-sync | providerId + sync window | 1 | paginar, cursor, rate limit |
| metadata-match | titleId + metadataVersion | 1 | revisión humana si ambiguo |
| ingest | sourceId + assetVersion | 1 | lease de origen, reserva disco |
| probe | objectId + hash | 1 | ffprobe, timeout |
| transcode | assetId + renditionProfileVersion | 1 VOD | prioridad, checkpoint por rendición |
| package-verify | assetVersion | 1 | verificar manifest y checksums |
| replicate | assetVersion + destination | 1 | copiar/verificar/activar |
| evict | replicaId + configVersion | 1 | no borrar última copia |
| repair | assetId + incidentId | 1 | reintentos limitados |
| live-record | channelId + time window | según medición | autorización y reserva |
| notify | recipient + eventId + channel | 2 | retry, dedup y consentimiento |
| analytics | bucket + metric | 1 | agregación incremental |
| search-index | entityId + version | 1 | idempotente |

Las concurrencias son arranque propuesto, no promesa de capacidad. Cada job incluye schemaVersion, attempt, traceId, subjectId, deadline y cancelToken; heartbeat y fencing para workers que pierden lease. Las cargas de live tienen su propio pool y presupuesto; no bloquear reproducción por tareas batch.

## API estándar
REST JSON `/v1`, paginación cursor, timestamps ISO UTC, `requestId`, errores `{code,message,details?}` sin secretos, `Idempotency-Key` para operaciones monetarias y creación de sesiones, `If-Match` para cambios de configuración. Socket.IO solo para progreso de jobs, dashboards y notificaciones; las apps TV pueden usar polling ligero. OpenAPI debe describir esquemas, scopes y errores; los adaptadores IPTV conservan contratos propios. Los tokens del API no sirven para acceder directamente a un bucket. Evitar CORS global y proteger CSRF cuando se usen cookies.

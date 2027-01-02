# 04 — Diseño de datos y API

El archivo [schema.prisma](../packages/db/prisma/schema.prisma) contiene el núcleo inicial de fase 1. Este documento define el modelo lógico de todas las fases; convertir cada grupo en migración incremental, no crear cientos de tablas vacías al inicio. Identificadores UUID, UTC, campos createdAt/updatedAt cuando aplica; borrado lógico en catálogo y cuentas, ledger/audit append-only. Índices y constraints adicionales en migraciones SQL revisadas. Todas las entidades tenant-scoped tienen tenantId, FK y filtros explícitos; usar claves compuestas para referencias entre recursos del mismo tenant. PostgreSQL row-level security puede añadirse como defensa adicional tras probar Prisma y pooling, no sustituye controles de aplicación.

## Modelo lógico completo
| Entidades | Campos y relaciones relevantes | Restricciones e índices |
|---|---|---|
| Tenant, Brand, Domain | tenant padre opcional; marca, configuración, host, verificación, estado | host normalizado único; aislamiento y control de tenant padre |
| User, Membership, Role, Permission, RolePermission | usuario global; membership tenant; rol fijo/personalizado; permisos por acción | usuario normalizado único; membership única; rol único por tenant; nunca asignar permisos superiores |
| Credential, RefreshSession, MfaFactor, Device, DevicePairing | hash, familia de refresh, MFA cifrado, dispositivo por cuenta, código temporal | hash token único; expiración, revocación, código de un uso |
| TermsVersion, TermsAcceptance | versión, locale, fecha, hash, actor, timestamp | aceptación única por usuario/versión; conservar prueba |
| Account, Profile, Plan, PlanVersion, Subscription, Entitlement, AddOn | cuenta cliente pertenece tenant; perfiles 1:N; suscripción referencia snapshot de plan; límites y extras | plan versionado e inmutable al vender; fechas válidas; índices account/status/expiry |
| CatalogTitle, Season, Episode, Genre, TitleGenre, Person, Credit, Artwork, Translation, Collection, CollectionItem | película o serie; temporadas y episodios; metadata localizada, colecciones ordenadas | TMDB por tipo único cuando presente; season/episode número único bajo padre; colección y posición |
| Channel, EpgProgram, ChannelMapping | canal 1:N programas; mapping proveedor; inicio/fin UTC | índice channel/start; evitar duplicados por source/program |
| RightsGrant, RightsEvidence, RightsScope | titular, proveedor, evidencia, vigencia, territorios, acciones, límites; alcance por título/canal | validación en todos los caminos; evidencia restringida; expiry index |
| Provider, ProviderCredential, SourceItem, ProviderHealth, ProviderSyncRun, SourceLease | fuente autorizada, referencia a secreto, ID externo, derechos y cupo; cursor/snapshot | provider+externalId+kind único; estado y expiración; leases con fencing |
| MediaAsset, Rendition, MediaObject, ObjectReplica, StorageBackend | master y variantes, objeto hash/bytes, copia en backend, estado/versiones | una maestra activa por contenido mediante índice parcial; unique rendition+profile; backend+key+version; no borrar última copia |
| CdnBackend, RouteHealth, TieringPolicy, StorageReservation, MigrationRun, UsageSample, Budget | origen/edge, región, capacidad, costos y límites, reservas, byte-horas | unique métrica/bucket/target; índice budget/period, lease expiración |
| ImportJob, UploadSession, TranscodeRun, RepairIncident, JobAttempt | estados, prioridad, idempotencyKey, input/version, resultado y error redactado | key única; index status/priority/availableAt; fenced updates |
| PlaybackSession, PlaybackEvent, PlaybackProgress, Favorite, WatchHistory, QoeAggregate | lease por cuenta y dispositivo; asset/canal; eventos mínimos; progreso por perfil; agregación | index account/status/expiresAt; progreso único por perfil+contenido; dedup eventId |
| LiveSession, RecordingWindow, RecordingSegment, PersonalRecording, RecordingQuota | canal y fuente activos, programa, objetos de grabación, cuota y cliente | una sesión activa por canal/origen cuando permitido; cuota reservada atómicamente |
| CatalogOffer, OfferItem, IptvCredential, IptvList | catálogo efectivo por tenant/plan/cuenta; credenciales de protocolo rotables; listas dinámicas | secretos protegidos, índices oferta/contenido; nunca exportar orígenes upstream |
| Sale, SaleLine, Payment, PaymentEvidence, Refund, InvoiceReference | venta manual o cobro de crédito; snapshot precio/moneda, referencia y prueba; estado | idempotencia; monto no negativo; referencia externa única por gateway; no doble contabilización |
| CreditWallet, CreditEntry, CreditRate, CreditPurchase | balance materializado + ledger inmutable, créditos por tenant, tarifa versionada | saldo no negativo, entrada única por operación; lock wallet; compensación no edición |
| SellerProfile, CommissionRule, CommissionEntry, CommissionPayout, SalesGoal | vendedor, tasa fija/porcentaje, snapshot venta, estado/pago | unique sale+rule; aprobación de payout; no recalcular histórico |
| Promotion, Coupon, Redemption, Referral | beneficio y vigencia, límites, referencias y elegibilidad | redemption idempotente, cupo atómico, evitar auto referidos |
| ExternalPlayerAccount, ExternalListLocalRef, License, LicenseBinding, VerifiedDomain, ProviderContract | cuenta externa; referencia local no credencial de ingestión; licencia y titular, expiración y cupo, dominio probado | un listado activo por cuenta; binding único; dominio normalizado único; expiración de prueba de dominio |
| AdCampaign, AdPlacement, AdCreative, AdEvent, AdRevenue | inventario, países, dispositivos, pacing, impresión/click, moneda | dedup evento y límites de frecuencia; no identificar menores para segmentación |
| Lead, Pipeline, PipelineStage, LeadActivity, CustomerTag, FollowUp | CRM tenant-scoped, vendedor asignado, historial y seguimiento | index tenant/stage/assignee/dueAt |
| Ticket, TicketMessage, TicketAssignment | cliente, tenant, estado, prioridad, respuestas internas/públicas, archivo | index tenant/status/priority; escaneo de adjuntos |
| ContentRequest, RequestStatusEvent | cliente y título solicitado, decisión manual y vínculo publicado | dedup solicitud abierta por cuenta/título; notificar una vez |
| NotificationTemplate, NotificationPreference, NotificationDelivery | locale/canal, versión, destinatario, resultado | idempotencia por evento/canal/usuario; consentimiento y supresión |
| Node, NodeCapability, NodeHeartbeat, NodeAction, DeploymentVersion | roles, IP privada, CPU/GPU/disco, heartbeat, acción allowlist y firma | credenciales de agente únicas; expiración y fencing; no shell remoto genérico |
| ConfigVersion, FeatureFlag, AppRelease, AuditEvent, OutboxEvent, ConsumerReceipt | historial de configuración, flags, versiones mínimas, eventos inmutables | version por scope/key; índice occurredAt/actor; unique eventId/consumer |
| Expense, CostAllocation, RevenueEntry, FxRate, FinancialPeriod, ReportExport | gasto, línea de ingreso, moneda, tipo cambio fechado, margen y reportes | cantidades enteras, no sumar MXN con USD sin FX; conciliación y período cerrado |
| BackupPolicy, BackupRun, RestoreRun, BenchmarkRun, Alert, Incident | retención, destino, integridad, prueba restore y carga controlada | estado, timestamps, actor, evidencia y límites |

### Relaciones principales
```mermaid
erDiagram
 TENANT ||--o{ ACCOUNT : owns
 TENANT ||--o{ MEMBERSHIP : grants
 USER ||--o{ MEMBERSHIP : joins
 ACCOUNT ||--o{ PROFILE : contains
 ACCOUNT ||--o{ SUBSCRIPTION : purchases
 PLAN_VERSION ||--o{ SUBSCRIPTION : snapshots
 ACCOUNT ||--o{ DEVICE : registers
 ACCOUNT ||--o{ PLAYBACK_SESSION : opens
 CATALOG_TITLE ||--o{ SEASON : contains
 SEASON ||--o{ EPISODE : contains
 CATALOG_TITLE ||--o{ MEDIA_ASSET : versions
 EPISODE ||--o{ MEDIA_ASSET : versions
 MEDIA_ASSET ||--o{ RENDITION : derives
 RENDITION ||--o{ MEDIA_OBJECT : packages
 MEDIA_OBJECT ||--o{ OBJECT_REPLICA : copies
 STORAGE_BACKEND ||--o{ OBJECT_REPLICA : stores
 PROVIDER ||--o{ SOURCE_ITEM : supplies
 RIGHTS_GRANT ||--o{ SOURCE_ITEM : permits
 CHANNEL ||--o{ EPG_PROGRAM : schedules
 TENANT ||--o{ SALE : receives
 SALE ||--o{ SALE_LINE : includes
 TENANT ||--o{ CREDIT_WALLET : owns
 CREDIT_WALLET ||--o{ CREDIT_ENTRY : records
```

## Invariantes y transacciones
- Concurrent playback: serializar por accountId con transacción PostgreSQL (`SELECT ... FOR UPDATE` sobre fila Account, o advisory lock transaccional). Eliminar/expirar leases lógicos, contar activos y reservar en la misma transacción. Redis puede acelerar pero no permitir bypass por caída. Idempotency-Key redevuelve sesión original solo al mismo dispositivo/cuenta. La sesión activa se considera válida con `expiresAt > now` y estado ACTIVE; renovar heartbeat solo si cuenta/suscripción/derechos válidos. Token de media con TTL no mayor al lease, margen corto. Prueba con 20 requests concurrentes al límite 2: exactamente dos nuevos leases.
- Dispositivos: registro atómico por cuenta, ID aleatorio de instalación y binding de token; no confiar únicamente en identificadores hardware. Al llegar al máximo, pedir eliminar desde portal o soporte. Desactivar revoca sesiones.
- Compra de créditos: verificar webhook firmado, consultar estado al gateway si se necesita, transacción con unique externalEventId y unique paymentId, ledger + balance + audit/outbox; webhook repetido no duplica créditos. Devolución genera entrada compensatoria aprobada; nunca saldo negativo ni borrar historial.
- Activación manual: vendedor registra transferencia y referencia, verifica evidencia según permisos; transacción crea venta, snapshot precio, suscripción, comisión y notificación; doble clic no vende dos veces. Renovar desde max(now, vigenteHasta) si activo, desde now si vencido. Reversión explícita con auditoría.
- Planes: versión nueva no modifica contratos vigentes sin migración explícita; límites por cuenta override validado y auditado. Catch-up adicional; DVR cuota incluida según plan.
- Derechos: default deny cuando expirados, territorios desconocidos o acción no permitida; evaluar antes de programar y antes de ejecutar. Revocación impide nuevas sesiones y deriva política de cierre según contrato.
- Media: activo solo después de checks; `MediaAsset` debe referenciar título película o episodio, nunca ambos. La migración de integridad usa una FK compuesta para restringir el tipo del título, `CHECK` para XOR e índices parciales para una maestra activa por sujeto.

## Contratos REST por módulo
Base `/v1`; A = admin con permiso específico, T = revendedor/tenant, U = cliente autenticado, D = dispositivo, I = servicio interno, P = público con rate limit. Cada operación exige validación, autorización por objeto y audit donde aplica. Crear especificaciones OpenAPI completas por tarea, incluyendo status 400/401/403/404/409/422/429/503 según contexto. Las rutas son propuesta técnica; no son implementación.

P0-05 implementa `GET /v1/health/live` y `GET /v1/health/ready`. La API genera un UUID por solicitud y lo devuelve en `X-Request-Id`. La comprobación de disponibilidad devuelve 503 cuando falla una dependencia, vence el tiempo de comprobación o comienza el cierre. El [contrato generado y validado](../packages/contracts/openapi/v1.json) describe ambas rutas.

| Módulo | Método y rutas | Acceso / comportamiento |
|---|---|---|
| Auth | POST /auth/login, /auth/refresh, /auth/logout, /auth/mfa/verify, /auth/reset-password; GET /auth/me | P/U; error genérico, no enumerar cuentas; rotación refresh y credencial de restablecimiento de un uso |
| Pairing | POST /pairing/start, /pairing/confirm; GET /pairing/:code/status; POST /pairing/exchange | D/U; código corto TTL, confirmación y rate limit, token de un uso |
| Admin cuentas | GET/POST /admin/accounts; GET/PATCH /admin/accounts/:id; POST .../suspend, .../reactivate, .../reset-password | A/T; recuperación solo vendedor/admin con permiso |
| RBAC | GET/POST /admin/roles; PATCH/DELETE /admin/roles/:id; GET /admin/permissions; PUT /admin/memberships/:id/role | A; no borrar rol fijo ni escalada |
| Tenants | GET/POST /admin/tenants; PATCH /admin/tenants/:id; PUT .../brand; POST .../domains/verify | A/T; dominio probado |
| Dispositivos | GET /me/devices; DELETE /me/devices/:id; GET /me/sessions; DELETE /me/sessions/:id | U; revocación y ownership |
| Perfiles | GET/POST /me/profiles; PATCH/DELETE /me/profiles/:id; POST .../unlock | U; PIN rate limit, menores |
| Planes | GET /plans; GET/POST /admin/plans; POST /admin/plans/:id/versions; PATCH .../availability | P/A; precios visibles; snapshot |
| Suscripción | GET /me/subscription; POST /admin/accounts/:id/renew; POST .../trial; PATCH .../limits | U/A/T; sin auto registro de prueba |
| Catálogo | GET /catalog/home, /catalog/movies, /catalog/series, /catalog/titles/:id, /catalog/series/:id/seasons, /catalog/episodes/:id | U/D; entitlement, perfil, licencia |
| Búsqueda | GET /search?q=&type=&genre=&year=&cursor=; GET /search/suggest | U/D; filtrar antes de devolver incluso sugerencias |
| Publicación | GET/POST /admin/catalog/titles; PATCH .../:id; POST .../:id/publish, .../unpublish, .../schedule; CRUD /admin/collections | A; derechos y asset readiness |
| Metadatos | POST /admin/catalog/:id/match; GET /admin/metadata/reviews; POST .../:id/resolve | A; corrección manual, TMDB license |
| Derechos | CRUD /admin/rights; POST /admin/rights/:id/approve, .../revoke | A; evidencia y aprobación separada |
| Proveedores | CRUD /admin/providers; POST .../:id/test, .../sync, .../pause; GET .../:id/health, .../sources | A; secretos write-only; autorización |
| Importación | POST /admin/imports; GET /admin/imports/:id; POST .../cancel, .../retry; POST /admin/uploads; POST .../:id/complete | A; cuota, idempotencia, multipart |
| Media | GET /admin/assets/:id; POST .../renditions, .../repair, .../retire; GET /admin/jobs; POST /admin/jobs/:id/cancel, .../retry | A; validación y estados |
| Storage/CDN | CRUD /admin/storage-backends, /admin/cdns; POST .../:id/test; GET /admin/storage/usage; POST /admin/migrations; PATCH /admin/tiering/policies | A; secreto cifrado, reserva y verificación |
| Playback | POST /playback/sessions; POST /playback/sessions/:id/heartbeat; DELETE .../:id; POST .../:id/qoe | U/D; lease, token breve, eventos batched |
| Media gateway | GET /media/:assetVersion/master.m3u8; GET /media/:assetVersion/:rendition/:segment; GET /media/keys/:keyId | D; autorización de edge, nunca entregar URL secreta |
| Progreso | PUT /profiles/:id/progress/:contentId; GET /profiles/:id/continue; GET/PUT/DELETE /profiles/:id/favorites/:contentId | U/D; idempotencia y timestamp |
| Live/EPG | GET /channels; GET /channels/:id/epg?from=&to=; POST /playback/sessions con channelId | U/D; IPTV entitlement |
| Catch-up/DVR | GET /channels/:id/catchup; POST /me/recordings; GET /me/recordings; DELETE .../:id; GET /me/recording-quota | U/D; derechos, cuota, add-on |
| IPTV compat | GET /iptv/player_api.php, /iptv/get.php, /iptv/xmltv.php; rutas de stream por ID opaco; adaptador portal Stalker separado | D; credencial IPTV exclusiva, scopes, respuestas compatibles probadas; no URL upstream |
| Ventas | GET/POST /admin/sales; POST .../:id/confirm, .../reverse; GET /me/purchases | A/T/U; transferencia manual |
| Créditos | GET /partners/wallet, /partners/ledger; POST /partners/credit-purchases; POST /admin/wallets/:id/adjust | T/A; ledger, aprobación |
| Webhooks | POST /webhooks/stripe, /webhooks/mercadopago, /webhooks/evolution | I externo firmado; raw body, dedup |
| Licencias | POST /player/licenses/validate; POST .../bind, .../transfer; GET /player/providers/resolve?domain=; CRUD /admin/licenses | D/A/T; dominio verificado, ticket offline firmado |
| Publicidad | GET /player/ads/config; POST /player/ads/events; CRUD /admin/ad-campaigns | D/A; reglas tienda, consentimiento y frecuencia |
| Comisiones | GET /admin/commissions; POST /admin/commission-payouts; GET /admin/sellers/:id/performance | A/T; ledger y snapshot |
| CRM | CRUD /crm/leads, /crm/pipelines; POST /crm/leads/:id/activities, .../follow-ups, .../convert | A/T; scopes y historial |
| Promociones | CRUD /admin/promotions; POST /sales/quote; POST /sales/:id/redeem | A/T; validación y cupos |
| Soporte | GET/POST /tickets; GET /tickets/:id; POST .../messages, .../assign, .../close | U/A/T; privado por tenant |
| Solicitudes | GET/POST /me/content-requests; GET /admin/content-requests; POST .../:id/approve, .../reject, .../fulfill | U/A; revisión manual; notificar |
| Notificaciones | GET /me/notifications; POST .../:id/read; PUT /me/notification-preferences; CRUD /admin/notification-templates | U/A; entrega idempotente |
| Config | GET /client/config; GET /admin/config; PUT /admin/config/:key; POST .../rollback; CRUD /admin/flags, /admin/releases | P/D/A; sin secretos al cliente, versión y ETag |
| Infraestructura | GET/POST /admin/nodes; POST .../:id/enroll-token, .../drain, .../actions; POST /internal/nodes/heartbeat | A/I; mTLS o clave corta, allowlist |
| Observabilidad | GET /admin/metrics, /admin/incidents, /admin/qoe; POST /admin/benchmarks; GET .../:id | A; agregados, carga solo laboratorio |
| Finanzas | GET /admin/reports/revenue, /expenses, /margin, /forecast; CRUD /admin/expenses, /budgets; POST /admin/report-exports | A/T; moneda y alcance; export asíncrono |
| Backup | CRUD /admin/backup-policies; POST /admin/backups, /admin/restores; GET /admin/backups/:id | A; restauración crítica con aprobación |
| Auditoría | GET /admin/audit; POST /admin/audit/exports | A; export protegido, redacción |

## Respuesta de sesión de ejemplo (datos sintéticos)
```json
{"sessionId":"00000000-0000-4000-8000-000000000001","manifestUrl":"https://media.example.invalid/media/v1/master.m3u8?token=demo","expiresAt":"2027-01-01T00:01:30Z","heartbeatSeconds":30,"availableQualities":[720,1080]}
```
El cliente interpreta `CONCURRENCY_LIMIT`, `DEVICE_LIMIT`, `SUBSCRIPTION_EXPIRED`, `CONTENT_NOT_ENTITLED`, `SOURCE_UNAVAILABLE`, `QUALITY_PENDING`, `CLIENT_VERSION_UNSUPPORTED`, `PARENTAL_PIN_REQUIRED` con textos ES/EN; no se filtran detalles internos.

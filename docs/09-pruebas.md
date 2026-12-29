# 09 — Estrategia de pruebas y criterios de lanzamiento

## Pirámide de pruebas
Vitest unitarias para dominio, validaciones, scoring, estado de jobs, plan, créditos, expiración y derechos. Integración con PostgreSQL/Redis reales aislados (Testcontainers o Compose), Supertest para Express, storage local/MinIO, webhook fixtures firmados, FFmpeg con clips sintéticos. E2E Playwright para admin/partners/clientes/play; Roku empaquetado, pruebas SceneGraph y hardware físico; no sustituir hardware por simulación. Contract tests OpenAPI y conectores por fixture, no usar servicios de terceros sin permiso. Tests de rendimiento con k6 u otro generador en laboratorio, sin atacar proveedores reales.

| Caso | Preparación / acción | Resultado exigido |
|---|---|---|
| AUTH-01 | login válido e inválido, usuario inexistente | no enumeración; access y refresh solo válido |
| AUTH-02 | reutilizar refresh rotado, reset manual | familia revocada, auditoría, no sesiones anteriores |
| RBAC-01 | vendedor tenant A solicita ID tenant B | 403/404 sin datos; todos los endpoints y exports |
| DEVICE-01 | 10 altas simultáneas con máximo 2 | 2 registros autorizados, resto rechazado |
| PLAY-01 | 20 solicitudes concurrentes al límite 2 | exactamente 2 leases; no expulsión |
| PLAY-02 | heartbeat cae, vence TTL, retry | lease libera cupo, token vencido bloquea media |
| PLAY-03 | cuenta vencida o sin entitlement live | denegar sesión incluso vía IPTV compat |
| PLAY-04 | segmento cacheado sin token | 401/403; con token válido funciona |
| PLAY-05 | perfil infantil busca adulto | no resultado ni sugerencia; PIN rate limited |
| RIGHTS-01 | licencia caduca entre queue y worker | no descarga, audit y estado bloqueado |
| RIGHTS-02 | lista privada de player externo | nunca aparece en ingest worker ni secretos backend |
| IMPORT-01 | reinicio durante descarga resumible | checksum correcto o reinicio seguro, sin duplicado |
| IMPORT-02 | input SSRF/redirect privado/symlink | bloqueado, sin conexión a endpoint prohibido |
| IMPORT-03 | espacio staging insuficiente | pausa, sin agotar disco; sesión activa protegida |
| META-01 | título ambiguo y año distinto | revisión manual, no fusión automática |
| MEDIA-01 | MP4/MKV fixture propio y fuente 720p | salida HLS compatible, no 1080 upscale |
| MEDIA-02 | job interrumpido y manifest parcial | no publicación; retry idempotente |
| MEDIA-03 | master nueva dañada | conservar anterior; alerta |
| MEDIA-04 | 720p/1080p listas alineadas | ABR sin salto indebido; AAC estéreo fallback |
| MEDIA-05 | retiro de variante con sesión activa | esperar drenado, mantener master |
| STORE-01 | copiar a B2 falla mitad | origen intacto, reserva libera y retry |
| STORE-02 | migrar y verificar checksum | activar destino antes de retirar origen |
| STORE-03 | intento borrar última copia | rechazo y auditoría |
| BUDGET-01 | consumo cruza 90/100% | alerta una vez; pausa batch sin cortar activos |
| LIVE-01 | 2 viewers mismo canal autorizado | una conexión upstream, 2 leases cliente |
| LIVE-02 | viewer canal distinto sin cupo | no excede proveedor, fallback o error |
| LIVE-03 | cierra último viewer | cerrar origen tras grace salvo grabación |
| LIVE-04 | origen falla y alternativo autorizado | recuperación o error controlado, no loop |
| EPG-01 | XMLTV con zona horaria y DST | ventana UTC correcta, parser seguro |
| DVR-01 | cuota al límite y dos solicitudes | reserva atómica, no excede bytes |
| CATCH-01 | plan sin addon intenta grabación | bloqueado aunque conozca ID |
| IPTV-01 | export M3U/compat con plan Streaming | VOD únicamente; nunca URL de proveedor |
| SEARCH-01 | índice contiene contenido no ofertado | query y suggest no filtran datos |
| SALE-01 | doble click y renovación anticipada | una venta; fecha correcta y comisión única |
| WALLET-01 | débitos concurrentes saldo insuficiente | no saldo negativo, ledger consistente |
| PAY-01 | webhook duplicado o fuera de orden | un abono, firma inválida rechazada |
| FIN-01 | compra créditos y consumo posterior | no doble ingreso; USD/MXN no sumados sin FX |
| LICENSE-01 | dominio impostor/sufijo | no licencia; solo dominio validado |
| LICENSE-02 | backend caído y ticket válido/vencido | modo externo funciona; premium temporal y fallback gratis |
| ADS-01 | premium y perfil infantil | reglas correctas, no segmentación infantil |
| PAIR-01 | código vencido/reutilizado | rechazo; token vinculado al dispositivo |
| CONFIG-01 | editar config con versión vieja | conflicto, no sobrescribe; rollback auditado |
| NOTIFY-01 | solicitud cumplida y evento repetido | una entrega por canal permitido |
| SUPPORT-01 | ticket tenant B abierto por A | no acceso ni metadatos |
| BACKUP-01 | pérdida DB en laboratorio | restaurar snapshot, verificar usuarios/ledger/activos |
| NODE-01 | heartbeat perdido y lease reprogramado | worker viejo no puede publicar (fencing) |
| ROKU-01 | control remoto, foco, Back, pause/seek | UX funcional sin bloquear hilo UI |
| ROKU-02 | fallos de red, audio, subtítulos, ABR | recuperación/error localizado y telemetría |
| ROKU-03 | versión incompatible | aviso y restricción solo según política |

## Carga y aceptación
Usar clips sintéticos propios con distintas resoluciones y tasas, un servidor upstream de laboratorio con contador de conexiones, latencia/pérdida simuladas y almacenamiento separado. Ejecutar progresivamente 1, 5, 10, 20 espectadores y subir solo si CPU, red y disco seguros. Medir p50/p95/p99 API, startup, rebuffer, throughput, RSS, GC, conexiones DB, disco, temperatura, throughput transcode y queue lag. Stop automático si disco supera 85%, temperatura insegura o error >5% sostenido (umbrales propuesta; calibrar). No generar tráfico de carga contra proveedor IPTV real. Registrar modelo de hardware, commit, perfil, fecha, bitrate, duración y datos crudos. Capacidad comercial = menor límite de red, CPU, GPU, disco, slots upstream y licencia con margen; no extrapolar solo 300 Mbps.

## Puertas de release
- CI verde, migración probada, backup y restore, secrets scan, dependencia y revisión de permisos.
- Derechos verificados, TMDB comercial, política de Roku aplicable y restricciones de publicidad/pagos/contenido. Si bloqueado, beta con fixture y flags off; no certificar ni vender contenido no autorizado.
- Roku físico: login, perfiles, home, VOD, live, EPG, audio/subs, errores, sesión y acceso; tests con hardware mínimo y actual disponibles.
- Soporte y runbooks: caída de DB/Redis, B2/CDN, origen, disco lleno, proveedor caducado, credential leak, rollback y restauración. Alertas verificadas.
- Criterios de fase correspondiente y aprobación humana. No prometer disponibilidad o capacidad hasta pruebas reales.

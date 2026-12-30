# 08 — Backlog ejecutable con Codex

No iniciar todas las fases a la vez. Cada fila es un entregable verificable y puede dividirse en PR pequeños. P0 es preparación de fase 1, no una fase comercial adicional. Las tareas con dependencia explícita pueden paralelizarse si no comparten migraciones o contratos. El orden de implementación recomendado es vertical: una película sintética reproducible antes de incorporar IPTV, luego controles de acceso y operación completa. No abrir producción hasta criterios de salida de fase 1 y licencias.

## Prioridad temporal

| ID | Depende | Entregable | Aceptación |
|---|---|---|---|
| ROKU-01 | P0-01, P0-04 | Reproductor de desarrollo independiente para una lista autorizada mediante Xtream o URL M3U/HLS. Catálogo de TV, películas y series con destacado, filas por categoría y búsqueda. | ZIP, pruebas del parser, navegación y reproducción verificadas en Roku físico |

ROKU-01 adelanta una prueba del cliente externo por decisión del propietario. Después se retoma el roadmap y se conservan las dependencias de F1-10, F1-12 y F3-01.

## P0 — Fundaciones
| ID | Depende | Tareas y subtareas | Aceptación / evidencia |
|---|---|---|---|
| P0-01 | — | Inicializar Git, pnpm workspace, Turborepo; fijar Node/pnpm; TS strict; scripts lint/typecheck/test/build; CI PR; crear AGENTS por app | clon limpio instala con lockfile; CI verde; README ejecutable |
| P0-02 | P0-01 | Inventario OVH/local, SO, RAM, espacio, red, CGNAT, QSV; medir laboratorio; registrar ADR de colocación | informe de hardware real y límites; no asumir GPU |
| P0-03 | P0-01 | Compose dev Postgres/Redis; Prisma init, schema inicial revisado, migración y seed sintético; test DB aislado | migración desde cero y sobre snapshot; sin secretos |
| P0-04 | P0-01 | Confirmar derechos, Roku elegibilidad/monetización, TMDB comercial, CDN; definir fixtures sintéticos y políticas | matriz de requisitos; bloqueantes explícitos; feature flags por tienda |
| P0-05 | P0-03 | Express bootstrap, config validation, requestId, error handler, OpenAPI, health, logs; SDK TS; outbox | contrato versionado, pruebas health/error, evento dedup |
| P0-06 | P0-02, P0-05 | Dokploy staging, redes privadas, Dockerfile, CI imagen, backup y restore básico | staging funcional; restore verificado; acceso DB externo bloqueado |

## Fase 1 — Plataforma funcional Roku + IPTV + pipeline multimedia
| ID | Depende | Tareas y subtareas | Aceptación / evidencia |
|---|---|---|---|
| F1-01 | P0-05 | Identity: usuarios, Argon2id, JWT, refresh rotation, MFA admin, reset manual, auditoría | reuse refresh revoca familia; reset invalida sesión; tests auth |
| F1-02 | F1-01 | Tenant, membresías, roles fijos/custom, permisos granulares; seed superadmin por comando | pruebas cross-tenant en todos los repositorios; sin escalada |
| F1-03 | F1-02 | Account, PlanVersion, suscripción manual mínima, vigencia, dispositivos, perfiles, PIN, límites y revocación | vendedor crea cuenta válida; vencida no reproduce; PIN infantil y límite dispositivo |
| F1-04 | F1-03 | Admin shell Next, menú según permisos, modo claro/oscuro, listado cuentas/planes/config, ES/EN | responsive; acciones bloqueadas en servidor incluso URL directa |
| F1-05 | F1-02, P0-04 | Catálogo películas/series/episodios/canales, derechos y evidencia, publicación/colecciones, metadata manual | default deny sin grant; CRUD y filtros; revocar bloquea acceso |
| F1-06 | F1-05 | Storage port local/S3, MinIO/B2, secrets write-only, test connection, objetos/replicas, cuotas | roundtrip fixture y checksum; objetos privados; failure conserva copia |
| F1-07 | F1-06 | Importación manual upload resumible, URL autorizada, carpetas, lotes; staging/reserva y BullMQ | resume tras reinicio; falta disco pausa; SSRF/path traversal bloqueado |
| F1-08 | F1-07 | ffprobe, perfil H.264/AAC, QSV/CPU, HLS 720p o nativa compatible, paquete/manifest/validación; un VOD a la vez | fixture reproducible; hash y decode; kill worker recupera; no subir contenido inválido |
| F1-09 | F1-08, F1-03 | Sesión de playback atómica, token media, HLS AES-128, gateway local, progreso básico, leases | 20 peticiones límite 2 => 2 activas; claves privadas; cierre y expiración |
| F1-10 | F1-09 | Roku beta: login, UI SceneGraph, perfiles, home, detalle, player, manejo foco/error y heartbeat | video sintético real en Roku físico; stop libera lease; no crash en navegación |
| F1-11 | F1-05, P0-04 | TMDB port y licencia comercial, match por ID, revisión manual, metadata ES/EN, créditos/atribución | ambiguo queda pendiente; sin duplicado por ID; fallos no borran metadata |
| F1-12 | F1-05 | Proveedores/rights: adaptadores Xtream, M3U y Stalker según contratos, pruebas con fixtures; XMLTV | parser limita input; capacidades documentadas; no suplantación; secrets redactados |
| F1-13 | F1-12 | Sincronización incremental, paginación, horarios, bajas lógicas, salud, EPG; fuente alternativa | catálogo no desaparece al fallar sync; cursor reanudable; duplicados no se crean |
| F1-14 | F1-13, F1-08, F1-11 | Importación híbrida, priorización, comparación maestra, fuente autorizada, playback durante ingestión solo con cupo; reglas de publicación | un slot autorizado no se excede; trabajo diferido cuando ocupado; versión anterior queda disponible hasta verificación |
| F1-15 | F1-08, F1-09 | ABR bajo demanda 480/720/1080/4K soportado, audio/subs, atomic manifest, retiro de variantes | variantes alineadas, no upscale, master conservada; Roku audio fallback AAC |
| F1-16 | F1-13, F1-09 | Live gateway compartido autorizado, lease upstream, remux, fanout, circuit breaker, failover, límite de capacidad | dos espectadores mismo canal usan una conexión permitida; canales distintos reservan cupo; cierre último libera origen |
| F1-17 | F1-16 | Catch-up propio, DVR cuota, EPG, retención, permisos/grabaciones, almacenamiento y addon | captura fixture autorizado; acceso solo elegible; cuota y expiración probadas |
| F1-18 | F1-09, F1-13 | Listas propias M3U/Xtream/portal compatible, credencial individual, filtro catálogo, EPG, stream IDs opacos | cliente externo de prueba; límites y expiración compartidos; no exponer upstream |
| F1-19 | F1-06, F1-15 | Tiering y migration, pinning, réplicas, presupuesto y reconciliación B2, eliminación por versión | copiar-verificar-activar-retirar; fallo no pierde datos; presupuesto pausa tareas |
| F1-20 | F1-19, F1-09 | CDN adapters y caché propia básica, edge auth, route selector y health | cache hit autorizado, no auth bypass; failover conserva sesión cuando viable |
| F1-21 | F1-10, F1-17, F1-15 | Roku UX completa propia: búsqueda, favoritos, continuar, idiomas, subtítulos, calidad, next, live/EPG, grabaciones, PIN, intro markers | prueba física de flujos; catálogo correcto por modalidad; navegación con control |
| F1-22 | F1-05, F1-11 | Meilisearch, autocompletado, filtros, index outbox, búsqueda autorizada, fallback simple | ninguna sugerencia filtra contenido no autorizado; rebuild recuperable |
| F1-23 | F1-09 | QoE, métricas de nodos, dashboards, alertas, tareas, repair jobs, logs | métricas sin URLs secretas; corrupt segment genera reparación; alertas con cooldown |
| F1-24 | F1-02, F1-04 | Config global/tenant dinámica, versionado y rollback; flags, releases, auditoría y términos versionados | conflicto ETag 409; rollback auditado; secreto no llega a clientes |
| F1-25 | F1-03, F1-10 | Pairing QR/código si permitido, compatibilidad y versión mínima, portal web clientes básico, Website comercial informativa | código una vez y expiración; no violar flujo Roku; cliente solo sus dispositivos |
| F1-26 | F1-03, F1-05 | Solicitudes manuales y estado, notificación disponible, email/in-app/Evolution API inicial; push en compatibles | notificación solo una vez; no enviar contraseña; preferencias |
| F1-27 | F1-19, P0-06 | Backups DB y configuraciones, réplica selectiva, restore y runbooks; capacidad y costos iniciales | restore aislado, checksum; alarmas de espacio; reporte real capacidad |
| F1-28 | F1-16,F1-20,F1-21,F1-23,F1-27 | QA integral, carga laboratorio, seguridad, beta cerrada, preparar certificación Roku | matriz de pruebas verde; derechos y tienda validados; aprobación manual de release |

Salida fase 1: reproducción real de VOD y live autorizado, EPG, Catch-up/DVR, ingestión, ABR, local/B2/CDN, cuentas con límites, admin y control de costos operativos. Ventas manuales mínimas para habilitar cuentas de prueba; sistema comercial completo en fase 2. No lanzar públicamente si faltan derechos, certificación o estabilidad.

## Fase 2 — Comercio, revendedores, finanzas y portales
| ID | Depende | Tareas | Aceptación |
|---|---|---|---|
| F2-01 | F1-03 | Venta manual/transferencia/evidencia, plan snapshot, renovación, pruebas, gracia | activación atómica, no duplicación, renovación anticipada acumula |
| F2-02 | F2-01 | Wallet y ledger, tarifa especial, crédito, ajustes y aprobación, saldo | concurrencia no permite negativo; reconciliación ledger |
| F2-03 | F2-02 | Stripe/MP checkout créditos, webhooks, dedup, refund | sandbox y webhook duplicado acreditan una sola vez |
| F2-04 | F2-02 | Partners: cuentas, crédito, renovaciones automáticas, catálogo/planes, límites y reportes | aislamiento probado; saldo insuficiente no activa |
| F2-05 | F2-01 | Vendedores, comisión fija/porcentaje, metas, bonos, pago | snapshot histórico inmutable, reversión compensatoria |
| F2-06 | F2-01 | Promociones, cupones, referidos y beneficios | cupos concurrentes no se exceden |
| F2-07 | F2-04 | CRM completo, embudos, etiquetas, actividades, seguimientos, WhatsApp | lead asignado y convertido, tenant aislado |
| F2-08 | F2-04 | Marca blanca revendedor, dominio verificado, precios propios, portal y catálogo | dominio probado, no confundir tenants por host |
| F2-09 | F2-01 | Finanzas, gastos y costo, reportes todas líneas (activar cuando existan), moneda y exports | ingresos sin doble contar créditos, reconciliación, filtros |
| F2-10 | F1-26,F2-04 | Tickets, soporte WhatsApp, alertas y plantillas; Clientes completo, Website | ticket privado; compras/dispositivos/renovación correctos |
| F2-11 | F2-03,F2-05,F2-09,F2-10 | E2E comercial, pruebas de fraude, restore y release | venta→activación→reproducción→reporte; refunds sandbox |

## Fase 3 — Player externo y monetización
| ID | Depende | Tareas | Aceptación |
|---|---|---|---|
| F3-01 | F1-10,F1-12 | Login externo explícito, una lista activa, adaptadores client-side, credenciales separadas y caché | falla CMTV no envía contraseña automáticamente a otro host; catálogo fixture externo |
| F3-02 | F3-01 | Modo básico/premium, historial/favoritos locales, licencia firmada offline, reemplazo lista | outage CMTV mantiene playback externo; licencia expira y vuelve gratis |
| F3-03 | F3-02,P0-04 | Licencia dispositivo/cuenta, mensual/anual/lifetime, binding/revoke; cobro según plataforma | cupo, transferencia y revocación; no checkout externo Roku prohibido |
| F3-04 | F3-03 | Ads own/direct/network, reglas plataforma, frecuencia, métricas/ingresos, exclusion premium | sandbox ads, consentimiento, reporte dedup, premium sin ads según plan |
| F3-05 | F3-04 | QA Roku externo y certificación actualización | hardware y matriz proveedores autorizados; flag off si tienda no aprueba |

## Fase 4 — B2B y marca blanca de aplicaciones
| ID | Depende | Tareas | Aceptación |
|---|---|---|---|
| F4-01 | F3-03,F2-08 | Contratos/licencias B2B, dominio DNS/HTTPS, límites, renovación y revocación | dominio no probado no desbloquea; expiración y cupos |
| F4-02 | F4-01 | Partners proveedor: uso, marca, licencia, configuración y reporte B2B | aislamiento de proveedor/revendedor; modalidad de cobro documentada |
| F4-03 | F4-01 | Marca dinámica firmada y fallback, temas/logo; build plantilla app independiente | cambio de dominio restaura marca; builds sin secretos; aprobación por tienda |
| F4-04 | F4-03,F2-09 | Conciliación B2B/white-label, pruebas de licencia offline y fraude | ingresos por frente y licencia verificados |

## Fase 5 — Aplicaciones adicionales
Secuencia propuesta, no prioridad comercial confirmada más allá de Roku. Cada cliente reutiliza API/contracts, matriz de codecs, flags y entitlement; evitar prometer mismo mecanismo de pago o push en todas las plataformas.
| ID | Depende | Tareas | Aceptación |
|---|---|---|---|
| F5-01 | F1-21 | CMTV Play Next.js, HLS.js/nativo, UX propia/externa según fase 3 | Chrome/Safari/Firefox, CORS y token correctos |
| F5-02 | F5-01 | Android y Android TV/Google TV, Kotlin/Media3 propuesta | teléfonos/TV, control remoto, pairing, store review |
| F5-03 | F5-02 | Amazon Fire TV, adaptación hardware/store | matriz Fire TV y política comercial |
| F5-04 | F5-01 | iOS/iPadOS y tvOS, Swift/AVPlayer propuesta | dispositivo real, StoreKit/políticas según alcance |
| F5-05 | F5-01 | Samsung Tizen y LG webOS, SDK/web según modelos | certificados, foco, códecs y modelos reales |
| F5-06 | F5-01 | Windows/macOS (evaluar Tauri vs nativo por reproducción) | paquetes firmados, codecs y actualizaciones |
| F5-07 | F5-02,F5-03,F5-04,F5-05,F5-06 | pruebas cross-device, sincronización, i18n, releases | progreso converge, límites globales, tienda por plataforma |

## Fase 6 — Escalabilidad avanzada
| ID | Depende | Tareas | Aceptación |
|---|---|---|---|
| F6-01 | F1-27 | Agente nodos, enrollment, inventario, heartbeat, roles, mTLS y acciones allowlist | agente revocado no opera; nodo caído replanifica |
| F6-02 | F6-01 | scheduling según capacidad, fencing, GPU NVIDIA/AMD/QSV/CPU | job no doble, capacidades reales y fallback |
| F6-03 | F6-02 | edge distribuido, multi-CDN avanzado, QoE steering, cache analytics | fallo edge alterna; costo y hit ratio medidos |
| F6-04 | F6-01 | aprovisionamiento aprobado, upgrades/drain/rollback, benchmarks controlados | acciones firmadas, dry-run y presupuesto; no shell arbitrario |
| F6-05 | F6-02,F6-03 | DB/Redis dedicados, HA y recuperación, alertas, capacity forecast | simulación failover y restore con RPO/RTO medidos |
| F6-06 | F1-11,F1-22 | IA opcional recomendaciones, match, clasificación; proveedor local/API y presupuesto | revisión humana, sin filtración, desactivable, sin otros usos IA |
| F6-07 | F6-05,F6-06 | optimización de costos, pruebas de escala y runbooks actualizados | benchmark reproducible, sin afirmaciones de capacidad no medida |

## Estimación de esfuerzo propuesta
No es cotización ni fecha de entrega. Para un desarrollador full stack con Codex, pruebas de hardware, integración multimedia y revisión externa: P0 2–4 semanas; fase 1 14–24 semanas; fase 2 6–10; fase 3 5–9; fase 4 4–8; fase 5 12–24+; fase 6 8–16. Total secuencial orientativo 51–95+ semanas; certificaciones, licencias, disponibilidad y bugs pueden ampliar considerablemente. Estimar cada tarea tras P0 y dividir las grandes. No paralelizar transcodificación en servidor inicial para acelerar el desarrollo. Hito inmediato: P0-01 y demo VOD sintética, no intentar cargar catálogo completo.

## Definition of Done común
Código revisado, pruebas automatizadas y negativas, migration reproducible, OpenAPI/ADR actualizados, logs sin secretos, permisos/tenant, estados de error, métrica relevante, i18n de UI, rollback documentado, test staging y evidencia en PROGRESS. Para cambios media, reproducir en Roku físico y verificar hashes. Para derechos, tienda o pagos, gate documental y aprobación. Una tarea bloqueada no se marca completa.

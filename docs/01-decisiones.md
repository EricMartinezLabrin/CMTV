# 01 — Registro de decisiones

Estado: confirmadas por el usuario, salvo ajustes de viabilidad o cumplimiento expresamente identificados. Las decisiones posteriores prevalecen sobre las anteriores.

| ID | Decisión | Resultado |
|---|---|---|
| Q01 | Plataformas | Roku primero; Android, iOS, Android TV, Fire TV, Tizen, webOS, Windows, macOS, web, Apple TV después. |
| Q02 | Formatos | Xtream, M3U/M3U8, Stalker; compatibilidad real según proveedor y dispositivo. |
| Q03 | Modalidades | Streaming: películas/series; IPTV: añade live, EPG y catch-up. |
| Q04 | Live | Híbrido bajo demanda; un origen compartido solo con redistribución autorizada. |
| Q05 | Distribución | Proxy ligero desde inicio para estabilidad; una conexión directa cuando sea viable; CDN configurable. |
| Q06 | Calidad | ABR, resoluciones múltiples, normalización automática al importar. |
| Q07 | Importación | Híbrida: masiva, bajo demanda, prioridades, horarios y límites. |
| Q08 | Metadatos | TMDB automático, corrección manual, coincidencias y duplicados. |
| Q09 | Almacenamiento | Popularidad, antigüedad, presupuesto, fijación manual. |
| Q10 | Acceso | Dispositivos, concurrencia, vigencia, IP/ubicación opcional, suspensión y cierre remoto. |
| Q11 | Comercio | Ventas, revendedores, créditos, promociones; Q13 define pagos. |
| Q12 | Revendedor | Marca blanca, dominio, catálogo, precios, portal. |
| Q13 | Pagos | Cliente por transferencia, vendedor registra manualmente; créditos mediante Stripe/Mercado Pago. |
| Q14 | Créditos | Tarifas configurables por modalidad, duración, conexiones, revendedor. |
| Q15 | RBAC | Roles fijos y personalizados, permisos granulares. |
| Q16 | UX | Perfiles, progreso, favoritos, historial, recomendaciones, PIN, búsqueda, audio/subtítulos, siguiente episodio, intro/créditos, tráiler. |
| Q17 | Player externo | Básico gratis; funciones premium de pago. |
| Q18 | Licencias | Anuncios, mensual, anual, vitalicia; B2B mensual/anual/vitalicia; proveedor decide cobro al cliente. |
| Q19 | Identificación B2B | Por dominio verificado, no código de activación ni API comercial. |
| Q20 | Marca B2B | Sin marca, marca dinámica o app independiente según licencia. |
| Q21 | Escala | Progresiva, agregar nodos especializados. |
| Q22 | Stack | Express/TS, Next.js, Prisma, PostgreSQL, Redis, BullMQ, FFmpeg, MinIO/S3, B2, Socket.IO, Roku, Docker/Dokploy, pnpm/Turborepo. |
| Q23 | Auth | Propia, JWT/refresh, Argon2id; 2FA de administradores. |
| Q24 | Protección | URLs firmadas, sesiones, HLS AES-128. No DRM como requisito inicial. |
| Q25 | Observabilidad | QoE, infraestructura, proveedores, tareas, costos, alertas, reportes históricos y todas las líneas de ingreso. |
| Q26 | Notificaciones | Email, WhatsApp Evolution API, push e internas, plantillas y reglas. |
| Q27 | Fuentes | Múltiples fuentes y failover. Usuario propuso importación desde listas de terceros en uso, máximo una conexión y solo ociosas, T&C en login. Ajuste obligatorio: no copiar listas privadas ni usar credenciales de usuarios para ingestión; solo fuentes de ingestión con autorización verificable, credenciales de servicio y disponibilidad confirmada. |
| Q28 | Versiones | Una versión maestra de mayor calidad por contenido; no conservar duplicados. Rendiciones derivadas no son duplicados. |
| Q29 | Listas propias | Dinámicas, por usuario/plan/revendedor; Xtream, M3U, Stalker. |
| Q30 | Publicación | Reglas configurables y revisión; colecciones, estrenos, restricciones de derechos. |
| Q31 | Roku | Beta y tienda pública si certifica. |
| Q32 | Estilo | Inspirado en Netflix, navegación de TV con portadas. |
| Q33 | Adultos | Configurable por fuente/plan/revendedor/cuenta, PIN; excluir donde plataforma no permita. |
| Q34 | Almacenamientos | Local/NAS, B2, S3 compatibles, múltiples, prioridades y migración. |
| Q35 | CDN | Comerciales y propios; costo, ubicación, latencia, caché, saturación. |
| Q36 | Backups | Integrales, retención, restauración, replicación selectiva, presupuesto. |
| Q37 | Nodos | Respuesta 5 no correspondía a opciones; se interpretó como gestión por agentes ampliada con aprovisionamiento, diagnóstico y rollback. Validar antes de desarrollar aprovisionamiento. |
| Q38 | Hardware | CPU, Intel QSV, NVIDIA NVENC, AMD AMF si soportado. |
| Q39 | Sincronización | Manual, programada e incremental; webhook si existe; novedades, bajas, EPG. |
| Q40 | Autorreparación | Failover, reparación de segmentos, reproceso y alertas. |
| Q41 | Despliegue | Dokploy, dev/staging/prod, CI, migraciones, rollback, flags y API versionada. |
| Q42 | Repositorio | Monorepo híbrido pnpm/Turborepo, despliegues independientes. |
| Q43 | Búsqueda | Meilisearch, filtros, autocompletado, tolerancia, voz si soportada; semántica sin IA adicional fuera de Q86. |
| Q44 | Publicidad | Propia, directa y redes externas; frecuencia, segmentación, informes; cumplir tiendas. |
| Q45 | Auditoría | Acciones, dinero, seguridad, credenciales cifradas, alertas y aprobaciones críticas. |
| Q46 | Soporte | WhatsApp y tickets internos; no chat propio en tiempo real ni IA de soporte. |
| Q47 | Pruebas gratis | Solo creadas manualmente por vendedor/revendedor. |
| Q48 | Expiración | Gracia configurable, recordatorios, renovar acumulando días, preservar datos, auto renovación con créditos, player externo gratuito. |
| Q49 | Localización | ES/EN, MXN/USD. |
| Q50 | Nombre | CMTV. |
| Q51 | Web | Admin, Partners, Play, Website. |
| Q52 | Vendedores | Comisiones fijas/porcentuales, metas, bonos, pagos, ranking. |
| Q53 | CRM | Embudos, leads, etiquetas, notas, seguimiento, WhatsApp, recuperación; aislamiento. |
| Q54 | Fases | Unir backend/Roku e ingestión/almacenamiento en fase 1; seis fases finales. |
| Q55 | Calidad | Clean Architecture, SOLID, OpenAPI, Vitest, E2E, ADR, AGENTS.md. |
| Q56 | Retención | Indefinida por defecto para datos de cuenta cuando sea lícito; borrado legal/solicitud válida, secretos y telemetría con retención mínima necesaria. |
| Q57 | Planes | Modalidad, duración, dispositivos, concurrencia, calidad, catálogo, estrenos, anuncios, premium, precio, créditos, comisión, disponibilidad. |
| Q58 | Backend | Monolito modular central + servicios intensivos desacoplados. |
| Q59 | Configuración | Dinámica, versionada, restaurable, global/tenant, secretos de arranque fuera del panel. |
| Q60 | Capacidad | Simulación, benchmarks, ancho de banda, capacidad, costo por espectador y alertas. |
| Q61 | API comercial | No. Solo API de aplicaciones, IPTV, webhooks privados e internos. |
| Q62 | Admin/Partners | SaaS responsive claro/oscuro. |
| Q63 | Carga | Navegador, URL autorizada, carpetas vigiladas, lote, resumible, progreso. |
| Q64 | Temporales | Límites, pausa, limpieza, conservar originales selectivamente e integridad. |
| Q65 | Catch-up | Grabaciones propias de canales autorizados, complemento de pago. |
| Q66 | DVR | Grabaciones personales con cuota; no cargo adicional confirmado. |
| Q67 | Canales virtuales | No. Solo proveedores externos autorizados. |
| Q68 | Versiones | Mínimos, flags, avisos, estadísticas, bloqueo cuando plataforma lo permita. |
| Q69 | Login TV | Usuario/contraseña, QR, código temporal, vinculación externa desde teléfono según tienda. |
| Q70 | Listas externas | Una activa por cuenta, reemplazable. |
| Q71 | Offline | Player externo directo, licencia temporal y caché local si falla CMTV. |
| Q72 | Licencias | Dispositivo, cuenta o dominio, límites, transferencia, revocación. |
| Q73 | Recuperación | Solo vendedores/admin autorizados; revocar sesiones. |
| Q74 | Promociones | Cupones, referidos, días, créditos, vigencia, límites, rentabilidad. |
| Q75 | Geografía | Sin bloqueos generales; respetar derechos territoriales. |
| Q76 | Finanzas | Gastos, costos, punto equilibrio, margen, alertas y previsión. |
| Q77 | Infraestructura | i7 7.ª gen, 12 GB RAM, HDD 500 GB, 300 Mbps simétricos, remoto Dokploy; VPS OVH USD 7/mes principal. |
| Q78 | Procesamiento | iGPU integrada; una tarea VOD simultánea, QSV sujeto a verificación; live separado. |
| Q79 | Rendiciones | Por demanda, conservar populares y maestra; eliminar derivadas poco utilizadas. |
| Q80 | Miss de catálogo | Reproducir origen autorizado mientras ingestión permitida sucede; no exceder límites. |
| Q81 | Ruteo | Selección inteligente almacenamiento/CDN/servidor. |
| Q82 | Presupuesto | Alertas 50/75/90/100, migración, suspensión de tareas, protección de activos, aprobación de excedente. |
| Q83 | QoE | Arranque, buffering, resolución, errores, velocidad y diagnóstico. |
| Q84 | Automatizaciones | No motor genérico; jobs y reglas por módulo. |
| Q85 | Concurrencia | Rechazar reproducción nueva cuando se alcanza límite; nunca expulsar automáticamente. |
| Q86 | IA | Solo recomendaciones, identificación TMDB fallida y clasificación. |
| Q87 | Perfiles | Límites por plan/cuenta, infantiles, PIN y preferencias. |
| Q88 | Solicitudes | Revisión manual y notificar al estar disponible; sin votación ni búsqueda automática. |
| Q89 | Portal | CMTV Clientes separado: plan, sesiones, dispositivos, credenciales IPTV, compras, solicitudes, soporte, renovación. |
| Q90 | Plan | Markdown modular para Codex, schema, endpoints, tareas, aceptación, pruebas, infra y costos. |

## Dependencias externas
La compatibilidad de Stalker, formatos y apps de tienda se valida con fixtures propios y autorización de proveedores. La publicación de Roku y los pagos de suscripciones dentro de Roku requieren revisión de políticas. En caso de conflicto, deshabilitar la funcionalidad incompatible o revisar el modelo comercial antes de publicar; no intentar eludir políticas.

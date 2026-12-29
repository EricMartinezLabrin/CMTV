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
- Validar Prisma schema inicial con CLI y revisar constraints SQL; endpoints y entidades de fases futuras se concretan al implementarlas. No hay código ejecutable de producción en este paquete.

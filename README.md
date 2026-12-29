# CMTV — Plan maestro de implementación

Versión 1.0 · 29 de diciembre de 2026 · Documento de planificación, no código de producción.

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
11. [Esquema Prisma inicial](prisma/schema.prisma): borrador del núcleo de fase 1; ampliar siguiendo el modelo lógico.
12. [AGENTS.md](AGENTS.md): reglas de trabajo de Codex.

## Cómo comenzar
Copiar este paquete al repositorio vacío de CMTV. Abrirlo con Codex, solicitar la tarea P0-01 de `docs/08-roadmap.md`, revisar cada PR y actualizar `PROGRESS.md`. No pedirle implementar todo en una sola ejecución.

## Límites y bloqueantes
- No se ha inspeccionado el VPS, el modelo exacto de CPU, la capacidad real de disco ni la disponibilidad pública del servidor local.
- No se han adquirido derechos audiovisuales, licencia comercial TMDB ni aprobación de Roku. Un login o aceptación de términos no concede derechos de terceros. Las listas aportadas por usuarios externos son privadas; no se utilizan como fuente de ingestión sin autorización independiente verificable.
- El esquema Prisma es una propuesta inicial sin validación mediante Prisma CLI; no desplegarlo directamente en producción.
- La aplicación Roku, el backend y el resto de los componentes aún no están implementados. Los umbrales y estimaciones son propuestas de arranque, sujetas a mediciones.

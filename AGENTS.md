# AGENTS.md — CMTV

## Antes de modificar código
Leer README, docs/01-decisiones.md, la especificación del módulo, docs/08-roadmap.md y PROGRESS.md. Seleccionar exactamente un ID de tarea, confirmar dependencias satisfechas y anotar alcance, archivos y aceptación. No iniciar tareas posteriores sin pruebas del requisito anterior. Las decisiones de Q01–Q90 son fuente de verdad; las decisiones técnicas propuestas pueden cambiar con ADR.

## Convenciones
- TypeScript strict, ESM cuando corresponda, pnpm con lockfile; elegir versiones soportadas al iniciar y fijarlas. Prisma con migraciones revisadas, PostgreSQL; nunca `db push` en producción.
- Módulos `domain`, `application`, `infrastructure`, `http`; dominio sin importaciones de Express, Prisma ni Redis. Adaptadores con contratos y pruebas. Validación de entrada/salida con Zod u otra única librería aprobada en ADR. OpenAPI generado/verificado.
- Moneda en unidades menores enteras (BigInt serializado como string); créditos enteros, ledger inmutable, idempotencia. Fechas UTC, zona horaria de visualización. IDs UUID; no exponer secretos ni URL de origen.
- Aislamiento de tenant en repositorios, consultas y jobs; prohibido confiar en tenantId del cliente sin comprobar pertenencia. Filtrar autorización por objeto. No usar credenciales de usuarios externos para importar contenido.
- Solo fuentes y fixtures propios/autorizados. No inventar adaptadores funcionales para protocolos no validados, no simular éxito. Nunca subir credenciales, videos, dumps o PII a Git.
- Separar control plane y media plane. Las descargas/FFmpeg no se ejecutan dentro del proceso HTTP. Jobs idempotentes, leases con fencing, límites por fuente y reintentos acotados.
- Registrar cambios operativos y financieros; redactar tokens, URLs y datos sensibles. Secrets mediante infraestructura y almacén cifrado. No desactivar controles para pasar pruebas.

## Proceso por tarea
1. Leer código existente y plan; escribir casos de prueba (positivo, negativo, permisos, fallos y concurrencia cuando aplique).
2. Implementar cambio mínimo y migración compatible. No modificar interfaces ajenas sin ADR.
3. Ejecutar `pnpm lint`, `pnpm typecheck`, `pnpm test`, y pruebas específicas; validar esquema y OpenAPI si cambian. Estos comandos son objetivo de P0, no existen todavía.
4. Si hay Roku, ejecutar empaquetado y pruebas de hardware; no afirmar haber probado hardware si no existe resultado.
5. Actualizar documentación, ADR y PROGRESS.md con commit, pruebas reales, pendientes y riesgos. Reportar resultados y bloqueantes, no marcar completo si falló una prueba.
6. Crear PR pequeño y reversible. Ningún deploy de producción, borrado de datos, cambio de cobro o secreto sin aprobación explícita.

## Límites de operación
No instalar software en servidores del usuario sin autorización. No generar datos de pago reales ni ejecutar cargas contra servicios de terceros. Las pruebas de carga usan origen de laboratorio y límites explícitos. No usar IA para soporte, subtítulos ni finanzas; únicamente los tres casos autorizados.

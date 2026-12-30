# 06 — Seguridad, privacidad, licencias y tiendas

## Puertas obligatorias de cumplimiento

La revisión documental, las evidencias pendientes y los flags de P0-04 se mantienen en la [matriz de requisitos de publicación](11-requisitos-publicacion.md).

1. Derechos de contenido: obtener evidencia contractual por proveedor y catálogo antes de descargar, almacenar, transcodificar, retransmitir o grabar. Términos aceptados al login no sustituyen autorización del titular audiovisual ni modifican límites del proveedor. No reutilizar credenciales del usuario externo para beneficio del catálogo CMTV, ni extraer listas privadas al backend. Si hay un acuerdo de suministro, usar credenciales de servicio separadas, revocables, con alcance y límites verificables.
2. Roku: revisar elegibilidad de aplicación IPTV de terceros, flujos de inicio de sesión, Roku Pay, publicidad, contenido adulto, privacidad y white-label antes de programar pantallas comerciales definitivas. La documentación consultada exige Roku Pay en apps de pago y flujos on-device para ciertos servicios. El modelo de transferencia manual puede funcionar fuera de Roku, pero no está garantizado que sea admisible dentro de la tienda. No anunciar transferencias o URLs de compra externa en Roku sin aprobación contractual. Mantener módulos comerciales desactivables por plataforma. Si certificación requiere cambiar la decisión, elevar ADR y obtener aprobación del propietario.
3. TMDB: gestionar licencia comercial y atribución, no asumir API gratuita para actividad con ingresos. Aplicar condiciones de imágenes y metadata. Mantener metadata manual de respaldo.
4. Protección de datos: retención indefinida solicitada solo cuando legalmente admisible y justificada. Implementar gestión de solicitudes, minimización de telemetría, consentimiento separado para marketing y términos versionados. No conservar contraseñas en claro, tokens vencidos, archivos temporales ni logs con PII indefinidamente. Consultar asesoría legal según jurisdicción antes de operar.
5. Contenido adulto: excluirlo de Roku y otras plataformas que no lo permitan; no recomendarlo ni mostrar carátulas a perfiles infantiles. PIN no sustituye política de tienda, ni verificación legal de edad. Feature flag por plataforma/tenant/cuenta y revisión de elegibilidad.

## Identidad y sesiones
Argon2id con parámetros calibrados en VPS; credenciales propias nunca se envían a un proveedor externo. JWT access corto (propuesta 10 min), refresh aleatorio rotativo almacenado solo hash, familia y detección de reutilización; revocar familia al reset/suspensión. Para web cookies HttpOnly/Secure/SameSite apropiado, CSRF y CORS allowlist; para Roku token limitado al dispositivo, storage seguro si existe; si no, reautenticar. MFA TOTP admin, recovery codes hasheados, bootstrap inicial por comando local seguro. Recuperación cliente únicamente vendedor/admin con verificación de identidad y auditoría; contraseña temporal de un uso, cambio obligatorio, revocar sesiones. Limitadores por IP/usuario/dispositivo con backoff, evitar enumeración y bloqueo DoS de terceros. Pairing código aleatorio, TTL 5 min propuesto, intentos limitados, mostrar identidad/dispositivo antes de confirmar, token one-time y PKCE-style challenge si aplica.

## Secretos y redes
Secretos de arranque vía Dokploy/env protegida o gestor de secretos; no `.env` en Git. Credenciales de fuentes autorizadas, CDN, storage y WhatsApp en cifrado envelope (AEAD AES-GCM, clave maestra fuera de PostgreSQL), rotación y acceso mínimo. Red privada WireGuard/Tailscale propuesta, firewall mínimo, acceso SSH por llave y allowlist, TLS público para API/media, mTLS agentes. API de admin no accesible por credencial IPTV. IP de usuario no confiable si `X-Forwarded-For` no proviene de proxy permitido. No abrir MinIO admin, DB, Redis, Dokploy ni agentes a internet. Backups cifrados y llaves recuperables por separado.

## Amenazas y controles
| Amenaza | Control / prueba |
|---|---|
| IDOR entre tenants | filtrar tenant y ownership en cada consulta, pruebas negativas cruzadas |
| SSRF por M3U, URLs y uploads | bloquear loopback, link-local, metadata cloud, privadas salvo origen interno aprobado, verificar DNS y redirecciones; egress firewall y sandbox |
| Archivos hostiles / FFmpeg | ejecutar sin root, read-only filesystem salvo staging, límites CPU/RAM, no ejecutar shell interpolado; timeout y allowlist de protocolos |
| Path traversal / symlink | normalizar y verificar path bajo raíz, rechazar symlink y nombres peligrosos |
| Fuga de URL y claves HLS | bucket privado, token corto, edge auth en cache hit, TLS, logs redacted, claves no cache públicas |
| JWT replay / refresh theft | expiración, binding, hash y rotación, revocación; no incluir contraseña en claims |
| Abuso de sesiones | reserva atómica, heartbeat, token asociado, no expulsar existentes automáticamente |
| Doble abono de créditos | webhook firmado, idempotencia y transacción ledger |
| DNS takeover B2B | prueba DNS/HTTPS, revalidación, normalización exacta, no confiar en redirects |
| Supply chain | lockfile, escaneo de dependencias/imágenes, SBOM, versiones fijadas y PR review |
| Agente comprometido | identidad por nodo, mTLS, permisos por rol, comando allowlist firmado/expira, no shell arbitrario |
| Borrado accidental | backup verificable, aprobación, tombstone, última copia protegida, dry-run |
| Inyección SQL/XSS | Prisma parametrizado, Zod, sanitización, CSP y escape; no raw SQL con interpolación |
| Fuga de terceros por telemetry | solo IDs opacos, errores redactados, no URLs con credenciales, sampling y retención |
| Fraude de ventas | doble confirmación para ajustes críticos, evidencia de transferencia, conciliación |

## Auditoría y privacidad
AuditEvent append-only: actor, scope, acción, recurso, timestamp UTC, correlationId, cambios redactados, razón y resultado. No almacenar secretos, tokens ni contraseñas en before/after. Exportación con permiso, fecha y expiración; auditoría de la exportación. Eventos de seguridad separados y alertas ante intentos anómalos. Permisos de exportar PII mínimos. Para datos de cuenta: conservar mientras finalidad legítima; solicitud válida de eliminación debe borrar/anonimizar y revocar acceso, conservar ledger exigible conforme obligaciones. Logs técnicos con retención propuesta 14–30 días, métricas agregadas más largas, backups con expiración; documentar excepciones. Datos de pago mediante gateway, nunca tarjetas. No usar historial de perfiles infantiles para segmentación comercial. En T&C explicar alcance del player externo, privacidad, no reclamar derechos de contenidos ajenos.

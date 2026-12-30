# 07 — Infraestructura, capacidad, costos y operaciones

## Inventario de P0-02

| Recurso | Servidor local, 30 de diciembre de 2026 UTC | VPS OVH |
|---|---|---|
| Sistema | Ubuntu 26.04.1 LTS, x86-64 | Pendiente de inspección |
| CPU | Intel Core i7-6500U (Skylake), 2 núcleos y 4 hilos | Pendiente |
| Memoria | 7,1 GiB totales, 4,9 GiB disponibles en la muestra. Swap de 4,0 GiB con 2,5 GiB ocupados. | Pendiente |
| Disco | HDD SATA de 465,8 GiB. El volumen ext4 activo tiene 98 GiB, con 75 GiB disponibles y 21 % de ocupación. LVM reporta 362,71 GiB sin asignar. | Pendiente |
| GPU | Intel HD Graphics 520 con `i915` y AMD Radeon móvil con `amdgpu`. El usuario local puede leer y escribir ambos nodos de render. | Pendiente |
| Red | Salida por Wi-Fi con señal de −44 dBm en una muestra. Ethernet sin portadora. La interfaz Tailscale está presente. Capacidad de subida y alcance de Tailscale pendientes de prueba. | El puerto SSH responde. El servidor rechazó la clave pública disponible para el usuario indicado. |

La estimación previa de 12 GB de RAM y CPU Intel de séptima generación queda reemplazada por el inventario. Los 300 Mbps simétricos informados siguen siendo una referencia. La IP de origen observada en el servidor está en una red privada. Para identificar CGNAT hace falta comparar la clase de dirección WAN del router con la salida pública observada.

### Mediciones de laboratorio

- El 30 de diciembre de 2026 UTC, en el filesystem del proyecto y con 21 % de ocupación, un único archivo temporal de 32 MiB en ext4 dio **72,8 MiB/s de escritura** y **89,4 MiB/s de lectura secuencial directa** (0,440 s y 0,358 s). La prueba usó Python 3, `O_DIRECT`, bloques alineados de 1 MiB, `fdatasync` al escribir, prioridad baja de E/S y un tiempo máximo de 20 segundos. El sensor más caliente marcó 52 °C antes y 42 °C al terminar. El archivo temporal se retiró al finalizar. La muestra caracteriza E/S secuencial corta. La E/S con concurrencia, la capacidad sostenida y SMART quedan pendientes.
- La GPU Intel tiene un dispositivo de render operativo a nivel del kernel. Falta reproducir una codificación H.264 QSV y comparar con CPU sobre el mismo fixture. `ffmpeg`, `ffprobe`, `vainfo`, `smartctl` e `iperf3` estaban ausentes del PATH durante el inventario. Para habilitar aceleración se requiere verificar el encoder, comprobar la salida con `ffprobe` y decodificarla.
- Tres conexiones TCP desde el servidor local al puerto SSH del VPS tardaron 82,7, 76,8 y 75,3 ms. Se midió `socket.create_connection` con un tiempo máximo de tres segundos por conexión. Queda pendiente medir el caudal en ambos sentidos con un flujo por sentido, datos sintéticos y topes de tiempo y bytes. Repetir en distintos momentos antes de estimar capacidad sostenida.

## Distribución inicial propuesta
| Lugar | Servicios | Observaciones |
|---|---|---|
| VPS | Dokploy, reverse proxy, API/control plane y admin si pruebas de RAM lo permiten | PostgreSQL/Redis solo si capacidad y disco suficientes; si no, mover datos a nodo adecuado o ampliar VPS. No alojar video. |
| Local | ingest/transcode/storage worker, media origin, live gateway limitado, MinIO o filesystem | una tarea VOD como máximo; QSV condicionado a la prueba del encoder y HDD compartido con el sistema. API/DB por red privada. |
| B2/S3 | assets calientes y/o copias verificadas, buckets privados | presupuestos, lifecycle y versiones. |
| CDN | entrega a usuarios, edge auth y caché | configurar después de verificar precio/contrato de video. |
| Externo independiente | backups críticos cifrados | no misma máquina/disco como única copia. |

No asignar toda la RAM disponible a contenedores: medir RSS y reservar SO/Dokploy. Propuesta local: reservar al menos 2 GB para SO/servicios base; worker VOD máximo inicial 3–4 GB si medición lo permite; MinIO y live según pruebas; priorizar gateway. VPS: ejecutar `free -h`, `lscpu`, `df -h`, `docker stats --no-stream`, revisar límites OVH antes de decidir colocalización. Local: `lsblk`, `df -h`, SMART con herramienta apropiada, `lspci`, `ls -l /dev/dri`, `vainfo`, `ffmpeg -encoders`, muestra de encode QSV/CPU y prueba de red. No activar GPU basándose únicamente en generación CPU. Diagnóstico real de 300 Mbps subida sostenida y simultaneidad, NAT y DNS; si CGNAT, usar origen accesible mediante red privada a edge/VPS compatible, evitando reenviar todo el tráfico por VPS pequeño.

### Capacidad de red teórica
Reserva 20% para estabilidad: 240 Mbps útiles supuestos. N=floor(240/bitrate total Mbps). 480p 1.2→200, 720p 2.5→96, 1080p 5→48, 4K 15→16. No son espectadores garantizados: tráfico de origen, descargas, protocolos, WiFi, HDD, ISP, picos de bitrate y CPU reducen capacidad. Si CDN cachea 90% de bytes, origen sirve aproximadamente 10% más misses/llenados; el edge tiene sus propios límites y tarifa. Una hora a 5 Mbps ≈2.25 GB decimales; 100 espectadores × 2 h/día × 30 días ≈13.5 TB transferidos al mes. Live proxy a 20 espectadores × 5 Mbps ≈100 Mbps salida más upstream; canales distintos consumen distintos slots. Limitar inicialmente live transcode; preferir remux y validar formato real.

### Capacidad de disco teórica
500 GB nominales no equivalen a espacio libre. Propuesta de ejemplo: 50 GB SO/servicios, 100 GB reserva/staging, 350 GB media. Si película 2h: 720p a 2.5 Mbps ≈2.25 GB; 1080p a 5 Mbps ≈4.5 GB; master más dos rendiciones ≈6.75 GB si master ya es 1080p y no se duplica, antes de overhead. 350 GB/6.75 ≈51 películas. Si master original adicional de 10 GB, total 16.75 GB y ≈20. Estimar espacio real por ffprobe, reservar input+outputs+scratch con margen, detener ingestión si supera umbral. No ofrecer un catálogo de decenas de TB en HDD inicial. RAID no es backup. Para crecer, añadir disco/NAS y réplica antes de expulsar B2; comprar hardware solo tras medición.

### Costos orientativos (USD/mes)
B2 tarifa consultada 6.95 USD/TB/30 días, byte-hora; egress incluido hasta 3× almacenamiento promedio, exceso 0.01 USD/GB salvo transferencia elegible a socios; CDN puede cobrar. Class D API puede tener cargo; no asumir todas las operaciones gratuitas. Subidas sin cargo de transferencia no significan almacenamiento gratis. Costo de restauración y versiones antiguas incluido en proyección. OVH 7 USD informado. No se conoce factura real de electricidad ni precios CDN/proveedores/TMDB.
| B2 medio | B2 almacenamiento | OVH + B2 (mínimo parcial) | Egress B2 incluido no socio |
|---:|---:|---:|---:|
| 0.5 TB | 3.48 | 10.48 | 1.5 TB |
| 1 TB | 6.95 | 13.95 | 3 TB |
| 5 TB | 34.75 | 41.75 | 15 TB |
| 10 TB | 69.50 | 76.50 | 30 TB |
Ejemplo 1 TB promedio y 10 TB salida directa no elegible: 7 TB exceso ≈70 USD, más 6.95 almacenamiento y 7 VPS. Con CDN socio elegible, transferencia B2 puede ser gratis pero se paga entrega CDN conforme contrato. Fórmula por hora vista: bitrate Mbps × 0.45 GB/h × precio marginal GB + costo de transcode asignado + cuota de storage + costos fijos asignados. Electricidad mensual kWh = W promedio ×24×30/1000; a 60 W son 43.2 kWh, multiplicar por tarifa local real. No convertir a MXN sin tipo de cambio fechado.

## Dokploy: procedimiento de instalación (no ejecutado)
1. Inventario, verificar conexión remota y permisos; preparar red privada y DNS. Mantener Dokploy principal y remoto existente; no reinstalar sin necesidad. Crear proyecto CMTV con ambientes dev/staging/prod. Build en CI/GitHub o servidor con recursos, evitar builds pesados en VPS.
2. Crear PostgreSQL y Redis privados con volúmenes persistentes, credenciales únicas, política de backup. Si se separan hosts, túnel privado y latencia medida; Redis no público. Configurar base de datos y buckets de staging separados.
3. Dockerfiles multi-stage, usuario no root, healthchecks, límites, secrets, logs. Desplegar API y web admin por Docker/Compose independientes; dominio TLS y proxy. `prisma migrate deploy` en job único previo al rollout, migraciones expand/contract, no `db push`. Configurar health readiness y liveness; no aceptar tráfico hasta esquema compatible.
4. Desplegar workers en remoto, montar volumen staging y media dedicado, `devices` para `/dev/dri` si autorizado y driver probado; no montar Docker socket dentro de workers. Definir reserva de disco y concurrencia 1. Registrar MinIO/local y probar put/get/delete de fixture. B2 con credencial limitada por bucket; probar lifecycle y acceso privado. CDN con autorización en edge; verificar que peticiones sin token incluso cache hit devuelvan 401/403.
5. Configurar Meilisearch, métricas y alertas de forma gradual; no instalar stack pesado completo sin medir memoria. Evolution API aislada y secretos; habilitar WhatsApp después de pruebas y consentimiento. Configurar email y push donde soportado.
6. Configurar CI: PR lint/typecheck/unit/integration/build/scan, imágenes etiquetadas por commit, despliegue staging manual/aprobado, smoke tests, aprobación producción, rollback imagen anterior compatible. Dokploy se encarga de despliegue; no duplicar orquestación. Rollback de DB por estrategia compatible/restore probado, no revertir migración destructiva automáticamente.
7. Ejecutar beta Roku con cuenta/activos sintéticos, pruebas de dispositivos y accesibilidad; cerrar bloqueantes legales antes de contenido comercial y certificación pública.

Variables propuestas: `DATABASE_URL`, `REDIS_URL`, `JWT_SIGNING_KEY_REF`, `MASTER_ENCRYPTION_KEY_REF`, `PUBLIC_API_URL`, `MEDIA_BASE_URL`, `INTERNAL_CA_REF`, `TMDB_API_KEY`, `STRIPE_WEBHOOK_SECRET`, `MP_WEBHOOK_SECRET`, `EVOLUTION_BASE_URL`, `EVOLUTION_API_KEY`, `NODE_ENROLL_SECRET` (temporal). Credenciales de storage/CDN individuales guardadas cifradas y no devueltas por API. En repo `.env.example` sin valores secretos. No exponer variables privadas en `NEXT_PUBLIC_*`.

## Observabilidad, backup y escalado
Métricas: CPU/GPU/RAM/disco, I/O, red, queue lag, tasa errores, p95 API, DB connections, cache hit bytes, startup delay y rebuffer ratio, uso por origen y costo. Logs estructurados con correlationId y rotación; alertas con dedup y cooldown. Primeros SLO propuestos: API p95 <500ms sin tareas multimedia, 99.5% mensual como objetivo no garantía, startup VOD p95 <5s en laboratorio, errores de arranque <1% de pruebas controladas; definir umbrales reales tras beta. Alertas disco 70/80/90%, no nuevos jobs si reserva insuficiente; temperatura y SMART. Backup PostgreSQL cifrado diario, retención propuesta 7 diarios/4 semanales/6 mensuales; objetivo RPO 24h, RTO 4h inicial, probar restauración en ambiente aislado. Replicar maestros críticos según presupuesto; inventario de hashes, prueba de restore, llaves separadas. No afirmar alta disponibilidad con dos servidores sin redundancia de DB/red.

Agente futuro: enroll token de un uso, identidad/mTLS, heartbeat capacidad, capabilities y versiones, drain/upgrade con firma, allowlist (restart/health/logs/deploy aprobado), logs auditados; sin ejecutar comandos arbitrarios del panel. Dokploy sigue dueño del despliegue; agente reporta capacidad y aplica acciones acotadas, no reemplaza SSH de administración. Aprovisionamiento automático condicionado a API de proveedor y aprobación de gasto; respuesta Q37 ambigua, validar alcance antes de habilitarlo. Escalar cuando p95, I/O o ocupación sostenida exceda umbrales, no por número teórico de clientes. Añadir storage antes de migrar más, nodo transcode cuando backlog supera objetivo, edge/live cuando ancho banda se satura; Postgres/Redis dedicados y réplica según crecimiento.

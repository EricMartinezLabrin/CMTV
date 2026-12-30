# 11 — Requisitos de publicación y laboratorio

Revisión de documentación pública el 30 de diciembre de 2026. El alcance de P0-04 incluye requisitos, evidencias pendientes y controles de activación. Las decisiones de esta página desarrollan Q13, Q27, Q31, Q33, Q35, Q44, Q69 y Q75. Los acuerdos aplicables se revisan para cada producto, territorio y versión antes de activar un canal.

## Matriz de requisitos

| Puerta | Qué se comprobó | Evidencia pendiente y comportamiento inicial |
|---|---|---|
| Catálogo propio y de proveedores | La autorización depende de los derechos y del alcance contractual. CMTV exige una concesión verificable por fuente y catálogo. [OMPI, contratos audiovisuales](https://www.wipo.int/en/web/copyright/activities/contracts) | El propietario o responsable de derechos debe aportar contrato, cadena de autorización y alcance por acción, territorio, ventana y plataforma. Ingestión, publicación y reproducción comercial quedan cerradas para las fuentes sin evidencia. |
| IPTV y publicación Roku | Roku contempla categorías como TVE y vMVPD, con requisitos de elegibilidad y certificación. La clasificación no concede aprobación al catálogo o al reproductor de CMTV. [Criterios de certificación de Roku](https://developer.roku.com/dev/docs/certification) | Clasificación de CMTV Streaming e IPTV y certificación de cada app/versión. Confirmar por separado la elegibilidad del reproductor de listas privadas y de marca blanca. |
| Beta Roku | Roku distingue las apps beta de las públicas. La guía admite hasta 20 participantes y advierte que la beta llama servicios de producción. [Publicación de apps Roku](https://developer.roku.com/dev/docs/channel-publishing-guide) | Permiso de la cuenta propietaria del canal y aprobación del grupo de prueba. La política de CMTV limita esta beta a fixtures propios y deja apagados compras, fuentes de terceros y anuncios. |
| Pagos y autenticación Roku | Los criterios 2.1, 2.2 y 2.5 requieren los flujos Roku Pay aplicables y autenticación en el dispositivo. Prohíben dirigir a métodos de pago externos dentro de la app. Roku documenta rendezvous para TVE bajo sus criterios. [Certificación de Roku](https://developer.roku.com/dev/docs/certification), [Roku Pay](https://developer.roku.com/dev/docs/roku-pay-requirements), [Vinculación TVE](https://developer.roku.com/dev/docs/authentication-and-linking) | Validar clasificación, acuerdo y capacidad Roku Pay antes de activar. Mantener desactivados transferencia, checkout externo y QR/código que envía al usuario fuera del dispositivo. Q13 sigue vigente para la operación manual fuera de Roku. |
| Publicidad Roku | La publicidad de video requiere la integración aplicable, privacidad y condiciones de inventario de Roku. [Requisitos de anuncios](https://developer.roku.com/dev/docs/video-advertisements) | Certificación de la integración y aprobación de inventario y privacidad. Verificar derechos para insertar publicidad por fuente. Mantener anuncios apagados y excluir segmentación infantil. |
| Contenido adulto y marca | Roku prohíbe material pornográfico en apps públicas, exige metadatos de tienda aptos para todas las edades y exige derechos sobre nombres y marcas. [Certificación de Roku](https://developer.roku.com/dev/docs/certification), [Publicación de apps Roku](https://developer.roku.com/dev/docs/channel-publishing-guide) | CMTV excluye el catálogo adulto de sus canales Roku. Marca blanca requiere el alcance de marca y la versión certificada. Web requiere revisión de edad y territorio, y comprobación de dominio para marca blanca. |
| TMDB comercial | TMDB distingue la licencia comercial del uso no comercial y exige atribución con aviso y logo aprobado en la aplicación. [FAQ de TMDB](https://developer.themoviedb.org/docs/faq) | Licencia para datos e imágenes, condiciones de caché, territorios y créditos verificados en la versión distribuida. El catálogo manual y las muestras propias siguen disponibles para desarrollo. |
| CDN de video | La opción depende de un producto que permita video, acceso privado al origen, costos y autorización en cada petición. [Backblaze con Bunny CDN](https://www.backblaze.com/docs/cloud-storage-integrate-bunnynet-with-backblaze-b2), [Política de video de Cloudflare](https://developers.cloudflare.com/fundamentals/reference/policies-compliances/delivering-videos-with-cloudflare/) | Cotización y presupuesto aprobados, términos compatibles con el catálogo real y prueba en origen de laboratorio. CDN comercial apagada hasta verificar el contrato y el acceso privado. |

### Evidencia de derechos por fuente

Guardar el documento original en almacenamiento de acceso restringido. Referenciarlo con un identificador interno desde `RightsGrant` y registrar responsable, origen, fecha de revisión, titular o licenciante, catálogo, plataforma, territorios, vigencia y cupo. Distinguir reproducción VOD, retransmisión live, copia, transcodificación, distribución vía CDN, grabación, catch-up y DVR. Registrar cómo revocar el permiso, qué sesiones pueden terminar y qué copias deben retirarse. La incorporación de derechos, consentimiento y privacidad se revisa en la jurisdicción aplicable, pendiente de definición.

Antes de programar y al ejecutar cada operación, verificar acción y ventana contra la concesión vigente. Una concesión vencida, revocada o sin cobertura bloquea nuevas acciones. Conservar trazabilidad de los cambios y separar secretos de servicio de credenciales, historial y listas del reproductor externo. La aceptación de términos solo registra el consentimiento del usuario para el flujo que corresponda.

### Comparación de CDN

| Opción | Encaje con la arquitectura | Prueba o decisión pendiente |
|---|---|---|
| Bunny CDN + B2 privado | Candidato para entregar HLS propio conservando el origen privado S3 compatible. La integración admite autenticación al origen, y la CDN documenta firmas por ruta para archivos HLS relacionados. [Integración B2](https://www.backblaze.com/docs/cloud-storage-integrate-bunnynet-with-backblaze-b2), [Firmas de ruta](https://bunny.net/blog/were-bringing-token-authentication-to-the-next-level/) | Confirmar costo y elegibilidad de egress por región y servicio contratado. Probar playlists, segmentos, expiración, fallo de origen y acceso denegado con la caché caliente. |
| Cloudflare Stream / Stream Delivery | Stream es un producto gestionado con almacenamiento, entrega y URLs firmadas. Stream Delivery es la opción de video Enterprise para caché/origen propio. [Política de video](https://developers.cloudflare.com/fundamentals/reference/policies-compliances/delivering-videos-with-cloudflare/), [Acceso firmado en Stream](https://developers.cloudflare.com/stream/viewing-videos/securing-your-stream/), [Tarifas de Stream](https://developers.cloudflare.com/stream/pricing/) | Comparar control del empaquetado, costos y compatibilidad con Roku. Los planes web generales quedan excluidos de esta evaluación de distribución de video. |
| Origen de laboratorio | Sirve fixtures propios por red local para comprobar reproducción, ingestión y mediciones iniciales. | Medir capacidad del origen real en P0-02. La prueba local no acredita cobertura, costo ni capacidad comercial de una CDN. |

Para aprobar una ruta, exigir bucket privado, autorización previa al caché incluso en hit, acceso directo al origen denegado, URLs de medios que respeten la sesión y claves HLS fuera de la caché pública. Probar acceso sin token y con token vencido tras calentar la caché, y acceso con token válido a playlists y segmentos. Medir hit ratio por bytes, transferencia de origen y latencia. Presupuestar almacenamiento, entrega, solicitudes y excedentes con cotizaciones fechadas. La selección y activación se registrarán al validar estas pruebas.

## Flags por canal

La matriz en [@cmtv/config](../packages/config/src/release-policy.ts) combina el flag solicitado, el canal efectivo y la evidencia vigente. El canal y las evidencias deben provenir de configuración controlada por el servidor para el producto, versión y territorio efectivos. Las pruebas del paquete cubren activación, revocación y valores desconocidos. Los futuros consumidores conectarán la matriz con sus operaciones y autorización de recursos.

| Canal | Activación prevista |
|---|---|
| `lab` | Solo `syntheticPlayback` cuando se activa explícitamente. Incluye pruebas en dispositivo de desarrollo con medios propios. |
| `rokuBeta` | Solo `syntheticPlayback` cuando se activa explícitamente y se aprueba esa beta. |
| `rokuStore` | `commercialPlayback`, `externalPlayer`, `rokuPay`, `ads`, `whiteLabel`, `tmdb` y `commercialCdn` requieren certificación y su evidencia específica. Vinculación fuera del dispositivo, checkout externo y catálogo adulto permanecen apagados. |
| `web` | Reproducción comercial, proveedor externo, vinculación, publicidad, catálogo adulto, marca blanca, TMDB y CDN se habilitan según su evidencia. El sitio de cliente final no incluye checkout externo. El cobro de créditos B2B pertenece al flujo de Partners. |
| Otras tiendas | Se deniega la activación hasta revisar y añadir el canal. |

La evidencia de publicación no sustituye derechos por objeto, restricciones de región y perfil, autenticación, vigencia de la suscripción ni límites de origen. Renovar o revocar las evidencias según el alcance aprobado y auditar cambios. La homologación de Roku y el plan de cobro dentro del dispositivo requieren una decisión posterior del propietario.

## Fixtures de laboratorio

| Fixture | Uso y resultado esperado |
|---|---|
| `patron-cmtv.mp4` y `patron-cmtv.m3u8` | Generados localmente desde un patrón geométrico de 8 segundos. H.264, 720p a 30 fps y AAC estéreo silencioso. La playlist VOD referencia segmentos TS locales de cuatro segundos. Validar metadatos y decodificación antes de usar. |
| `catalogo.m3u` | Catálogo sintético de un canal para pruebas de parser. La URL en `example.invalid` es un marcador y solo se sustituye por un origen de laboratorio autorizado al probar reproducción. |
| `guia.xml` | XMLTV con el mismo ID de canal y dos programas contiguos expresados con zonas distintas. El primer programa empieza a las 12:00 UTC y el segundo a las 12:30 UTC del mismo día. |
| Seed de P0-03 | Tenant de laboratorio, plan inactivo y título sin publicar. La aprobación o revocación usada en pruebas de flags es sintética. |

```bash
bash packages/testkit/fixtures/media/generate.sh
```

El generador requiere Bash y FFmpeg con los filtros `testsrc2`, `anullsrc` y el encoder `libx264`. Devuelve la ruta de un directorio nuevo donde guardar y verificar el resultado. Los binarios generados, logs con URLs y datos de servicios externos quedan fuera de Git. Para Xtream y Stalker se requieren más adelante contratos y muestras autorizadas del protocolo efectivo.

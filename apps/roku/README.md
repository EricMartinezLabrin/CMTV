# CMTV para Roku

Versión de desarrollo independiente de CMTV. Abre una lista autorizada de un proveedor IPTV mediante Xtream o una URL M3U/HLS. Lee la lista y reproduce directamente desde el dispositivo. La edición de desarrollo se instala por ZIP en un Roku físico.

## Instalar y usar

1. Activa el modo desarrollador en el Roku. En la misma red, abre en el navegador la dirección que muestra el dispositivo e inicia sesión en su instalador. [Guía oficial de Roku](https://developer.roku.com/dev/docs/developer-setup)
2. En **Development Application Installer**, carga `cmtv-iptv-roku.zip` y selecciona **Install**.
3. **CMTV** abre en el formulario de inicio de sesión. En esta versión de desarrollo, al aceptar **Usuario** aparece **URL del proveedor** en la misma pantalla. Introduce la URL base de Xtream, con el puerto indicado por tu proveedor, y la contraseña. En el teclado de la contraseña, el botón **Mostrar / ocultar** alterna la visibilidad. Pulsa **Aceptar** para guardar el texto o vuelve al teclado para seguir escribiendo. Pulsa **Iniciar sesión** para cargar la lista. Si ya tienes una URL M3U/HLS completa, pulsa **Opciones** en el formulario para abrirla directamente.
4. En el menú superior, elige **TV**, **Películas** o **Series** con las flechas y confirma con **OK**. Usa **Abajo** para entrar al destacado y a los carruseles, y **Atrás** desde el catálogo para regresar al menú. En los carruseles, usa izquierda y derecha para recorrer una fila y arriba o abajo para cambiar de categoría. Pulsa **OK** para reproducir y **Atrás** para detener y volver al catálogo.
5. El botón **Buscar** del menú encuentra títulos y categorías en las tres secciones. Elige una sección para salir de la búsqueda. **Opciones** abre el formulario del proveedor desde el catálogo. Durante una carga, **Atrás** cancela y permite reintentar. La escena recupera el formulario si la descarga se agota o el Task no devuelve un resultado.

Introduce los datos directamente en el televisor. Después de cargar contenido compatible, CMTV guarda la sesión en el registro del Roku con cifrado del dispositivo y vuelve a cargar la lista al abrir la app. **Cerrar sesión**, en el menú superior, borra la sesión guardada. **Borrar datos** también descarta el formulario. Desde los carruseles, **Atrás** o **Arriba** en la primera fila llevan al menú superior.

Los días restantes aparecen en el catálogo cuando Xtream informa un vencimiento. Si la fuente es M3U/HLS o el proveedor omite el dato, la app muestra **Vencimiento no disponible**. [Referencia de información de cuenta Xtream](https://github.com/worldofiptvcom/xtream-codes-api/blob/master/docs/player-api/user-info.md)

La URL aparece en esta versión sin consultar cuentas de CMTV y el acceso externo se activa al pulsar **Iniciar sesión** con el destino indicado. La app pide confirmación antes de usar HTTP y recuerda esa autorización para la sesión guardada. Para HTTPS activa la validación del certificado del servidor. Usa el endpoint canónico de un proveedor autorizado de confianza, ya que el transporte nativo puede seguir redirecciones del proveedor. Los errores presentados por CMTV omiten las URLs y credenciales. Los registros de depuración del dispositivo pueden contener detalles del transporte, por lo que se deben revisar antes de compartir. [Registro cifrado de Roku](https://developer.roku.com/dev/docs/roregistry) [Cifrado del dispositivo](https://developer.roku.com/dev/docs/rodevicecrypto)

## Compatibilidad

- Xtream se limita al perfil `get.php` con `m3u_plus` y salida `m3u8`. La disponibilidad varía por proveedor. [Referencia del perfil compatible](https://github.com/worldofiptvcom/xtream-codes-api/blob/master/docs/utilities/playlists.md)
- Acepta catálogos M3U con URLs absolutas HLS, MP4 o MKV y manifiestos HLS directos. La reproducción depende del códec, modelo y sistema del Roku. Los enlaces MPEG-TS directos, Stalker y flujos que exigen DRM o headers personalizados quedan fuera de esta edición. [Formatos de Roku](https://developer.roku.com/dev/docs/media)
- Clasifica las entradas compatibles de la lista por las rutas de Xtream y, en listas genéricas, por categoría o formato cuando se puede inferir el tipo. **Series** muestra los episodios compatibles presentes en la lista. [Referencia de rutas Xtream](https://github.com/worldofiptvcom/xtream-codes-api-documentation/blob/master/ENDPOINT_REFERENCE.md#streaming-endpoints)
- Abre el catálogo con el primer lote de entradas compatibles y agrega las siguientes en segundo plano. Puedes cambiar de sección, buscar y reproducir mientras se completa la lista. Antes del primer lote puedes cancelar con **Atrás**. Desde el catálogo, **Configurar IPTV** detiene la sincronización y permite reintentar con los mismos datos.
- El lector espera hasta 90 segundos por el primer lote y hasta cinco minutos desde el inicio si ya encontró contenido. Después de abrir el catálogo, 40 segundos sin nuevos datos terminan la descarga. Si se corta la sincronización, el catálogo disponible permanece visible con el aviso **Lista parcial**. Se conservan los límites de 32 MiB y 2500 entradas compatibles, con espacio para 1000 canales, 750 películas y 750 episodios. El primer lote aparece cuando el Roku puede leer líneas completas de la descarga y encuentra al menos una entrada compatible.

## Compilar y verificar

Desde la raíz del monorepo, con Node y pnpm según el README:

```bash
pnpm install --frozen-lockfile
pnpm --filter @cmtv/roku lint
pnpm --filter @cmtv/roku test
pnpm --filter @cmtv/roku build
```

El ZIP queda en `apps/roku/dist/cmtv-iptv-roku.zip`. El simulador prueba el parser, el perfil Xtream, los formatos, la clasificación y la búsqueda del catálogo. Para validar en Roku, instala el ZIP, carga la lista, recorre las tres secciones, busca un título, reproduce y vuelve con **Atrás**. Para una prueba sin proveedor, sirve el HLS sintético del [laboratorio](../../docs/11-requisitos-publicacion.md#fixtures-de-laboratorio) desde un origen en tu red y ábrelo por URL. Registra modelo, versión de Roku OS y el resultado de cada acción.

Para la prevalidación de Roku, comprueba el icono y la pantalla de arranque en HD y FHD, el teclado de contraseña con voz y el regreso al inicio de Roku al pulsar **Atrás** desde el catálogo. En la consola de BrightScript, registra `AppDialogInitiate`, `AppDialogComplete` y `AppLaunchComplete` durante el primer acceso. Mide la respuesta con una lista pequeña y otra grande de laboratorio, incluida una respuesta lenta que deba mostrar resultados parciales o permitir reintentar.

## Enlaces directos y Direct to Play

El cliente 0.1.9 acepta `contentId` y `mediaType` al iniciarse y mediante `roInput` con la app abierta. Un enlace recibido antes del acceso se conserva hasta que el usuario carga la lista. La reproducción se resuelve en la lista activa por ID y tipo. El enlace nunca se usa como URL de reproducción.

En una lista M3U administrada por CMTV, añade un `cmtv-id` estable y único a cada entrada que se vaya a vincular. Usa entre 1 y 128 caracteres ASCII alfanuméricos, guion o guion bajo, con un primer carácter alfanumérico. Los IDs distinguen mayúsculas y minúsculas. El cliente admite `livefeed` para canales, `movie` para películas y `episode` para episodios individuales. Evita derivar IDs de credenciales, URLs, nombres o posiciones en la lista.

Para verificar el flujo en hardware con contenido sintético, añade una entrada como esta a una lista propia servida desde un origen de laboratorio. Sustituye la dirección reservada por la URL del fixture HLS en ese origen.

```m3u
#EXTM3U
#EXTINF:-1 cmtv-id="cmtv-lab-tv",Canal sintético CMTV
https://lab.example.invalid/patron-cmtv.m3u8
```

En el [probador de enlaces de Roku](https://developer.roku.com/dev/docs/implementing-deep-linking#testing-deep-linking-in-the-app), usa `cmtv-lab-tv` y `livefeed`. Prueba **Launch** con la app cerrada y carga la lista de laboratorio cuando aparezca el formulario. Prueba **Input** con la app abierta, con y sin un video en reproducción. Repite con un ID desconocido, un tipo incorrecto y un ID duplicado. Registra si el dispositivo reproduce la entrada correcta o vuelve al catálogo.

El HLS abierto por URL directa y las listas externas sin `cmtv-id` se reproducen desde el catálogo. Para la voz desde el inicio de Roku falta integrar el catálogo público autorizado con Roku Search y, según la modalidad aprobada, comunicar el estado de autenticación. La selección por ID de serie y la reanudación de VOD siguen pendientes.

La pantalla de acceso usa el [logotipo de Cuentas México](images/cuentas-mexico.png) proporcionado por el propietario. El encabezado del catálogo retoma su mosaico verde, blanco y rojo. El fondo del catálogo [costa-cmtv.jpg](images/costa-cmtv.jpg) se creó con ImageGen integrado. Las tarjetas se trazan en SceneGraph con nombres y categorías de la lista.

> Use case: photorealistic-natural. Asset: 16:9 background for the CMTV television app home screen. Wide cinematic photograph of a rugged coast at blue hour, with deep navy sea, an atmospheric teal band near the horizon, and a prominent dark cliff on the far right. The left half is deep, nearly solid midnight blue with soft low-contrast texture so white overlay text will be easy to read. Keep the brightest details in the upper right and the bottom dark. Sophisticated, restrained grading, realistic photography, no people, no text, no graphics, no logos, no watermarks.

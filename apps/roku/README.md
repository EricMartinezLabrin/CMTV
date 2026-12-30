# CMTV Player para Roku

Versión de desarrollo independiente de CMTV. Abre una lista autorizada de un proveedor IPTV mediante Xtream o una URL M3U/HLS. Lee la lista y reproduce directamente desde el dispositivo. La edición de desarrollo se instala por ZIP en un Roku físico.

## Instalar y usar

1. Activa el modo desarrollador en el Roku. En la misma red, abre en el navegador la dirección que muestra el dispositivo e inicia sesión en su instalador. [Guía oficial de Roku](https://developer.roku.com/dev/docs/developer-setup)
2. En **Development Application Installer**, carga `cmtv-iptv-roku.zip` y selecciona **Install**.
3. Abre **CMTV Player**. En el menú izquierdo, introduce **Servidor Xtream**, **Usuario Xtream** y **Contraseña Xtream**. Escribe la dirección base con el puerto indicado por tu proveedor. Usa **Cargar Xtream**. Para una URL completa, usa **Abrir URL M3U/HLS**.
4. Navega a la lista con el control remoto y pulsa **OK** para reproducir. **Atrás** detiene la reproducción y vuelve a la lista. **Buscar en la lista** acepta el nombre total o parcial del canal. **Borrar sesión** elimina la lista y las credenciales de la app.

Introduce los datos directamente en el televisor. La app los conserva en memoria durante la sesión y pide confirmación antes de usar HTTP. Para HTTPS activa la validación del certificado del servidor. Usa el endpoint canónico de un proveedor autorizado de confianza, ya que el transporte nativo puede seguir redirecciones del proveedor. Los errores presentados por CMTV omiten las URLs y credenciales. Los registros de depuración del dispositivo pueden contener detalles del transporte, por lo que se deben revisar antes de compartir.

## Compatibilidad

- Xtream se limita al perfil `get.php` con `m3u_plus` y salida `m3u8`. La disponibilidad varía por proveedor. [Referencia del perfil compatible](https://github.com/worldofiptvcom/xtream-codes-api/blob/master/docs/utilities/playlists.md)
- Acepta catálogos M3U con URLs absolutas HLS, MP4 o MKV y manifiestos HLS directos. La reproducción depende del códec, modelo y sistema del Roku. Los enlaces MPEG-TS directos, Stalker y flujos que exigen DRM o headers personalizados quedan fuera de esta edición. [Formatos de Roku](https://developer.roku.com/dev/docs/media)
- Mantiene una lista durante la sesión y hasta 2500 entradas compatibles. La descarga tiene un límite de 20 segundos y el parser limita el tamaño y la cantidad de líneas.

## Compilar y verificar

Desde la raíz del monorepo, con Node y pnpm según el README:

```bash
pnpm install --frozen-lockfile
pnpm --filter @cmtv/roku lint
pnpm --filter @cmtv/roku test
pnpm --filter @cmtv/roku build
```

El ZIP queda en `apps/roku/dist/cmtv-iptv-roku.zip`. El simulador prueba el código BrightScript del parser, el perfil Xtream y los formatos. La validación física requiere instalar el ZIP, cargar tu lista, buscar un canal, reproducir y volver con **Atrás**. Para una prueba sin proveedor, sirve el HLS sintético del [laboratorio](../../docs/11-requisitos-publicacion.md#fixtures-de-laboratorio) desde un origen en tu red y ábrelo por URL. Registra modelo, versión de Roku OS y el resultado de cada acción.

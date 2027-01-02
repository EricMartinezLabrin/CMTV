# CMTV — Estado de implementación

| Tarea | Estado | Evidencia | Bloqueante |
|---|---|---|---|
| P0-01 | Completada | Clon limpio verificado y [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52616032483) en el [PR #1](https://github.com/EricMartinezLabrin/CMTV/pull/1) | — |
| P0-02 | Pendiente | Inventario y mediciones en nodos reales | Datos de acceso al VPS OVH y al servidor local pendientes |
| P0-03 | Completada | Pruebas locales y [CI con Compose verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52639686608) en el [PR #2](https://github.com/EricMartinezLabrin/CMTV/pull/2) | — |
| P0-04 | Completada | Matriz, fixtures y [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52651684578) en el [PR #3](https://github.com/EricMartinezLabrin/CMTV/pull/3) | — |
| ROKU-01 | Bloqueada | ZIP 0.1.12 con restauración de sesión, vencimiento y navegación al menú | Probar en Roku físico y confirmar el catálogo y la modalidad con Roku |

## P0-01

- P0-01 empieza sin dependencias previas. La base documental publicada está en `b418636` y la implementación en `2725ce9`, rama `p0-01/fundaciones`. Los commits locales `312cb30` y `48019b2` se conservan como evidencia de la verificación previa.
- El alcance cubre Git, pnpm y Turborepo, versiones fijadas, TypeScript estricto y los comandos de calidad. Incluye `.github/workflows/ci.yml`, guías locales para las siete apps de la arquitectura, la prueba de herramientas en `packages/testkit`, README y ADR 016.
- El 29 de diciembre de 2026, un clon local nuevo con Node.js 24.24.0, pnpm 12.30.1 y un almacén vacío ejecutó `pnpm install --frozen-lockfile`, `pnpm lint`, `pnpm typecheck`, `pnpm test` (1 prueba) y `pnpm build` correctamente. Node cargó la salida ESM compilada y el clon conservó el lockfile intacto.
- En el clon temporal, ESLint rechazó una variable sin uso, `typecheck` y `build` rechazaron un parámetro con `any` implícito, y el build fallido no emitió el archivo inválido. La instalación congelada rechazó un manifiesto con una versión distinta del lockfile.
- `actionlint` 1.7.12 validó el workflow sin errores. El runner Ubuntu 24.04 de [CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52616032483) verificó la instalación congelada, lint, typecheck, Vitest y build en el PR #1.
- P0-01 solo incorpora herramientas y documentación. Las migraciones, el contrato OpenAPI y las pruebas de Roku corresponden a las tareas que introduzcan esos cambios.

## P0-03

El alcance incluye Compose de desarrollo, Prisma en `packages/db`, migraciones revisadas, seed sintético, pruebas de integración y su ejecución en CI. La aceptación exige aplicar las migraciones desde cero y sobre un snapshot sintético, con aislamiento de las bases y sin credenciales versionadas.

- P0-01 quedó completada en `c2fd396`. P0-02 conserva su estado pendiente hasta recibir los datos de acceso.
- ADR 017 registra PostgreSQL 18.7, Redis 8.2.13 y Prisma 7.10.1. Las migraciones `20261229000100_init` y `20261229000200_integrity` materializan el modelo original y añaden integridad y fechas UTC.
- El 29 de diciembre de 2026 pasaron la instalación congelada, lint, typecheck, Vitest (12 pruebas unitarias) y build. Prisma validó el esquema y `migrate diff` confirmó que coincide con la base migrada.
- Una instancia temporal PostgreSQL 18.7 pasó las dos aplicaciones de migraciones y del seed, la restauración y actualización del snapshot y las siete pruebas de integración. El snapshot conservó el importe de unidades menores superior a `Number.MAX_SAFE_INTEGER` y la fecha UTC. La instancia se ejecutó fuera de Docker porque la sesión no tiene acceso a su socket local.

- La implementación está en `c69ea0a`, rama `p0-03/base-datos`. GitHub Actions pasó la instalación congelada, lint, typecheck, Vitest, build y `pnpm test:db` con las imágenes de Compose. [Ejecución de CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52639686608)

## P0-04

El alcance incluye una matriz de derechos, Roku, TMDB y CDN en `docs/11-requisitos-publicacion.md`, flags por canal de distribución en `packages/config` y muestras de laboratorio en `packages/testkit`. La aceptación exige requisitos y bloqueantes trazables, flags restrictivos por defecto y fixtures reproducibles con pruebas. La dependencia P0-01 está satisfecha.

- El 30 de diciembre de 2026 se revisaron los requisitos oficiales. La matriz y ADR 018 documentan la evidencia que aún falta para derechos, certificación, TMDB y CDN comercial. Las aprobaciones externas siguen como condiciones de lanzamiento.
- Pasaron `pnpm install --frozen-lockfile`, lint, typecheck, Vitest (29 pruebas, 17 de flags) y build. Node cargó el módulo ESM compilado.
- FFmpeg y FFprobe verificaron el MP4 H.264/AAC estéreo silencioso, la playlist HLS con dos segmentos de cuatro segundos y su decodificación. Se comprobó la correspondencia de canal y las horas UTC del XMLTV. La reproducción en Roku físico corresponde a la fase de implementación del cliente.

- La implementación está en `bcb84ed`, rama `p0-04/politicas-de-publicacion`. GitHub Actions pasó la instalación congelada, lint, typecheck, Vitest, build y la integración PostgreSQL/Redis. [Ejecución de CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52651684578)

## ROKU-01

Alcance en `apps/roku`: ZIP de desarrollo, acceso directo Xtream mediante lista M3U con salida HLS, entrada de URL M3U/HLS y catálogo con destacado, carruseles por categoría y búsqueda. Depende de P0-01 y P0-04, ambas completadas. Aceptación: análisis, pruebas del parser, ZIP instalable y prueba de navegación y reproducción en el dispositivo. La distribución comercial sigue sujeta a certificación.

- El 30 de diciembre de 2026 pasaron la instalación congelada, lint, typecheck del workspace, pruebas y build. La suite BrightScript cubre dirección de origen, perfil Xtream, M3U/HLS, formatos compatibles y límites. La validación del ZIP comprobó su integridad, manifiesto y contenido.
- El ZIP se genera en `apps/roku/dist/cmtv-iptv-roku.zip`. El [README de Roku](apps/roku/README.md) explica el sideload y la prueba con una fuente autorizada. Queda pendiente verificar la carga, reproducción y navegación con el proveedor en el Roku del propietario.

- El reproductor inicial de `2a133e1` pasó CI en el [PR #4](https://github.com/EricMartinezLabrin/CMTV/pull/4). Por prioridad del propietario, la misma edición añade un destacado con fondo original, carruseles de tarjetas por categoría y búsqueda sin agregar funcionalidades comerciales.

- La interfaz de TV en `498dcc4` pasó lint, las pruebas BrightScript de agrupación y búsqueda, build, validación del ZIP 0.1.2 y la [CI del PR #4](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52655744455). Pendiente confirmar carga, navegación con el control remoto, reproducción y retorno al catálogo en el equipo físico.

- El propietario confirmó la instalación en hardware de 0.1.2 y reportó que la carga quedaba en espera. El ZIP 0.1.3 abre en un formulario y ofrece el modo IPTV por separado. El temporizador de la escena, la cancelación y los errores recuperables cubren la ausencia de respuesta del Task. El flujo conserva la política de acceso sin enumeración de cuentas. La autenticación real de CMTV requiere F1-01.
- Para 0.1.3 pasaron la instalación congelada, lint, typecheck, tests y build. Se verificaron el manifiesto, los controles iniciales y el temporizador del ZIP. Sigue pendiente reproducir una lista real con 0.1.3 en el Roku físico.
- La versión 0.1.4 incorpora el logotipo autorizado proporcionado por el propietario y la identidad de Cuentas México TV en el formulario y el catálogo.
- La versión 0.1.5 muestra la URL del proveedor al aceptar el usuario y conserva los datos hasta la acción explícita de borrado o el cierre de la sesión. El simulador ejecutó los callbacks del formulario para probar la conservación de los campos y la alternancia de visibilidad de contraseña. Como la API de CMTV sigue pendiente, la URL aparece localmente en esta edición y el envío al proveedor requiere pulsar **Iniciar sesión**.
- En Roku físico, el propietario reportó que el diálogo de contraseña de 0.1.5 dejaba de responder al cambiar su visibilidad. La versión 0.1.6 mantiene fijos los botones del diálogo y alterna solo el campo seguro. La prueba de regresión verifica dos alternancias y la aceptación posterior del texto.
- Con 0.1.6, el Roku físico llegó a la carga de la lista y mostró el error de límite. En 0.1.7 el Task lee la descarga temporal por bloques, elimina el corte de 30.000 líneas y puede devolver las primeras 2500 entradas compatibles. Mantiene límites de descarga y de tiempo. La regresión simula una lista de 9 MiB con lectura de bloques y prueba una entrada que aparece después de 30.000 líneas.
- La versión 0.1.8 del [PR #4](https://github.com/EricMartinezLabrin/CMTV/pull/4) restaura el nombre **CMTV** y añade al menú del catálogo **TV**, **Películas**, **Series** y **Buscar**. La búsqueda abarca títulos y categorías de las tres secciones. El lector reserva espacio para cada tipo para que un bloque grande de canales no excluya películas y episodios posteriores. Pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test` y `pnpm build`. Se verificaron la integridad del ZIP, su manifiesto y los cuatro controles. Falta probar la navegación, la búsqueda y la reproducción de esta versión en el Roku físico.

- El commit base `96b22a9` corrige los errores de sintaxis observados durante la preparación de la 0.1.8. La revisión de precertificación de ROKU-01 abarca escena, descarga, manifiesto, imágenes y pruebas BrightScript. La escena usa teclado estándar con voz, registra las señales del primer acceso y devuelve al inicio de Roku con **Atrás** desde el catálogo principal. El lector comprueba un plazo de 8 segundos y la escena tiene un límite de espera de 10 segundos. El manifiesto incluye pantalla de arranque e iconos HD y FHD. El cambio de espera puede devolver catálogos parciales en conexiones lentas. Quedan pendientes el hardware físico, los enlaces directos, las funciones de VOD largo, la elegibilidad del flujo externo y la revisión oficial de Roku.

- Verificación de precertificación: pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test` y `pnpm build`, además de lint, test y build directo de `@cmtv/roku`. El ZIP 0.1.8 pasó la comprobación de integridad y contiene las cuatro imágenes RGB opacas con las dimensiones declaradas. El simulador comprobó el regreso desde ajustes y reproducción, la salida desde el catálogo y la alternancia de visibilidad de contraseña.

- La 0.1.9 amplía ROKU-01 sobre `c47968d`, con P0-01 y P0-04 completadas. Los cambios abarcan el arranque, el manifiesto, la escena y el parser. El cliente recibe `contentId` y `mediaType` al arrancar y mediante `roInput` en primer plano, y resuelve canales, películas y episodios que tengan un `cmtv-id` en la lista activa. Las pruebas cubren parámetros ausentes o inválidos, catálogo vacío, ID duplicado, tipo incorrecto, espera hasta cargar la lista y sustitución de un video en curso. Pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test`, `pnpm build` y lint, test y build de `@cmtv/roku` sin caché. El ZIP pasó la comprobación de integridad y contiene el indicador `supports_input_launch=1` y el módulo de enlaces. Faltan las pruebas físicas, integración pública con Roku Search, autenticación de Roku cuando corresponda, enlaces de serie y reanudación de VOD. Confirmar con Roku si admite el flujo externo antes de enviar el paquete a certificación.

- En Roku físico se observó el mensaje del temporizador de la escena que cancela la carga. La 0.1.10 restaura 40 segundos para descarga y análisis y 50 segundos para la supervisión de la escena. El lector comprueba el plazo por bloque y devuelve contenido parcial si ya encontró entradas. Reutiliza las expresiones de análisis de la lista y conserva los datos del formulario al reintentar. Pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test` y `pnpm build`. La regresión simula una lista que entrega entradas después del límite anterior, comprueba el corte entre bloques y distingue el caso sin entradas. Se verificaron versión, integridad y temporizadores del ZIP. Pendiente confirmar carga y reproducción con la lista del propietario en Roku físico.

- La 0.1.11 del [PR #4](https://github.com/EricMartinezLabrin/CMTV/pull/4) entrega el primer lote compatible al catálogo mientras el Task sigue leyendo la lista. Los lotes siguientes agregan contenido a los carruseles sin cambiar el filtro, reenfocar la escena ni reiniciar el reproductor. El Task espera hasta 90 segundos por el primer lote y continúa hasta cinco minutos en total, con un límite de 40 segundos sin datos después del primer lote. El catálogo indica si la carga quedó parcial y conserva el contenido recibido. Pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test` y `pnpm build`; se verificó el ZIP. Las pruebas simulan lectura antes del fin de la descarga, actualizaciones durante la reproducción, lotes de solicitudes obsoletas y errores después del primer lote. Pendiente validar en Roku físico que el transporte expone los bloques mientras descarga y que la navegación y reproducción funcionan durante la sincronización.

- La 0.1.12 del [PR #4](https://github.com/EricMartinezLabrin/CMTV/pull/4) guarda la sesión local después del primer lote compatible, cifra los datos con la clave del dispositivo y vuelve a cargar la lista al iniciar. **Cerrar sesión** elimina el registro. Una consulta asíncrona a Xtream obtiene el vencimiento cuando el proveedor lo informa. **Arriba** desde la primera fila y **Atrás** desde los carruseles devuelven el foco al menú. Pasaron `pnpm lint`, `pnpm typecheck`, `pnpm test` y `pnpm build`. Se verificó el ZIP y se probaron la validación del formato de sesión, la autorización HTTP recordada, el cálculo de días y el acceso al menú. Queda pendiente confirmar escritura y restauración del registro tras apagar el Roku y cierre de sesión en hardware.

Estados: pendiente, en progreso, bloqueada, en revisión, completada. Registrar fecha, commit/PR, comandos de prueba y resultados, cambios de decisión, migraciones, notas de despliegue y próximos pasos.

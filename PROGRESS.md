# CMTV — Estado de implementación

| Tarea | Estado | Evidencia | Bloqueante |
|---|---|---|---|
| P0-01 | En revisión | Clon limpio verificado y [CI verde](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52615883353) | [PR #1](https://github.com/EricMartinezLabrin/CMTV/pull/1) pendiente de revisión |

## P0-01

- P0-01 empieza sin dependencias previas. La base documental publicada está en `b418636` y la implementación en `2725ce9`, rama `p0-01/fundaciones`. Los commits locales `312cb30` y `48019b2` se conservan como evidencia de la verificación previa.
- El alcance cubre Git, pnpm y Turborepo, versiones fijadas, TypeScript estricto y los comandos de calidad. Incluye `.github/workflows/ci.yml`, guías locales para las siete apps de la arquitectura, la prueba de herramientas en `packages/testkit`, README y ADR 016.
- El 29 de diciembre de 2026, un clon local nuevo con Node.js 24.24.0, pnpm 12.30.1 y un almacén vacío ejecutó `pnpm install --frozen-lockfile`, `pnpm lint`, `pnpm typecheck`, `pnpm test` (1 prueba) y `pnpm build` correctamente. Node cargó la salida ESM compilada y el clon conservó el lockfile intacto.
- En el clon temporal, ESLint rechazó una variable sin uso, `typecheck` y `build` rechazaron un parámetro con `any` implícito, y el build fallido no emitió el archivo inválido. La instalación congelada rechazó un manifiesto con una versión distinta del lockfile.
- `actionlint` 1.7.12 validó el workflow sin errores. El runner Ubuntu 24.04 de [CI](https://github.com/EricMartinezLabrin/CMTV/actions/runs/52615883353) verificó la instalación congelada, lint, typecheck, Vitest y build en el PR #1.
- P0-01 solo incorpora herramientas y documentación. Las migraciones, el contrato OpenAPI y las pruebas de Roku corresponden a las tareas que introduzcan esos cambios.

Estados: pendiente, en progreso, bloqueada, en revisión, completada. Registrar fecha, commit/PR, comandos de prueba y resultados, cambios de decisión, migraciones, notas de despliegue y próximos pasos.

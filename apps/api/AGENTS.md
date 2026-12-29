# CMTV API

Sigue las [reglas del repositorio](../../AGENTS.md), la [arquitectura](../../docs/02-arquitectura.md) y los [contratos](../../docs/04-datos-api.md).

- Mantén Express en `http` y las dependencias de infraestructura fuera del dominio.
- Valida entradas y salidas, documenta contratos en OpenAPI y comprueba permisos por recurso y tenant en el servidor.
- Delega descargas, transcodificación y entrega multimedia a los servicios del media plane.

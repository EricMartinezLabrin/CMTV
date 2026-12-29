# CMTV Clientes

Sigue las [reglas del repositorio](../../AGENTS.md) y la [especificación de productos](../../docs/05-productos.md).

- Usa Next.js y comprueba en el servidor que el cliente posee la cuenta y los recursos solicitados.
- Exige reautenticación para consultar o rotar credenciales IPTV. Usa cookies de sesión seguras y protege contra CSRF.
- Mantén separados los flujos de soporte y solicitud de renovación de los permisos comerciales.

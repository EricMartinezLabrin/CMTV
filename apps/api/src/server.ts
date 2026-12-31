import { once } from 'node:events'
import { createServer } from 'node:http'
import { ConfigError, loadConfig } from './config.js'
import { createApp } from './http/app.js'
import { createDependencies } from './infrastructure/dependencies.js'
import { createIdentityCrypto, readIdentityKey } from './infrastructure/identity-crypto.js'
import { createIdentity } from './infrastructure/identity-service.js'

async function start() {
  const config = loadConfig(process.env)
  const crypto = config.AUTH_ACCESS_KEY_FILE && config.AUTH_MFA_KEY_FILE
    ? await createIdentityCrypto(await readIdentityKey(config.AUTH_ACCESS_KEY_FILE), await readIdentityKey(config.AUTH_MFA_KEY_FILE))
    : undefined
  const dependencies = createDependencies(config.DATABASE_URL, config.REDIS_URL, crypto !== undefined)
  const shutdown = new AbortController()
  const app = createApp({
    probes: dependencies.probes,
    shutdown: shutdown.signal,
    log: (entry) => console.log(JSON.stringify(entry)),
    identity: crypto && createIdentity(dependencies.db, crypto),
    trustedProxy: config.AUTH_TRUST_PROXY,
  })
  const server = createServer(app)
  server.listen(config.API_PORT, config.API_HOST)

  try {
    await once(server, 'listening')
  } catch {
    await dependencies.close()
    throw new ConfigError('No se pudo abrir el puerto de la API.')
  }
  console.log(JSON.stringify({ event: 'api.started' }))

  const stop = () => {
    if (shutdown.signal.aborted) return
    shutdown.abort()
    const force = setTimeout(() => server.closeAllConnections(), 5_000)
    force.unref()
    server.close(() => {
      clearTimeout(force)
      void dependencies.close().catch(() => {
        console.error(JSON.stringify({ event: 'api.shutdown_failed' }))
        process.exitCode = 1
      })
    })
  }
  process.once('SIGTERM', stop)
  process.once('SIGINT', stop)
}

void start().catch((error: unknown) => {
  const message = error instanceof ConfigError ? error.message : 'Inicio fallido.'
  console.error(JSON.stringify({ event: 'api.start_failed', message }))
  process.exitCode = 1
})

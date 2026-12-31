import { once } from 'node:events'
import { createServer } from 'node:http'
import { ConfigError, loadConfig } from './config.js'
import { createApp } from './http/app.js'
import { createDependencies } from './infrastructure/dependencies.js'

async function start() {
  const config = loadConfig(process.env)
  const dependencies = createDependencies(config.DATABASE_URL, config.REDIS_URL)
  const shutdown = new AbortController()
  const app = createApp({
    probes: dependencies.probes,
    shutdown: shutdown.signal,
    log: (entry) => console.log(JSON.stringify(entry)),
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

import { randomUUID } from 'node:crypto'
import { apiError, healthPaths, liveHealth, requestIdHeader, unavailableHealth } from '@cmtv/contracts'
import express from 'express'
import type { ErrorRequestHandler } from 'express'
import { isReady } from '../application/readiness.js'
import type { ReadinessProbe } from '../application/readiness.js'

export type LogEvent = {
  event: 'http.response' | 'http.error'
  requestId: string
  status: number
  durationMs?: number
}

export function createApp(options: {
  probes: readonly [ReadinessProbe, ReadinessProbe]
  shutdown: AbortSignal
  log: (event: LogEvent) => void
}) {
  const app = express()
  app.disable('x-powered-by')
  app.disable('etag')

  app.use((_req, res, next) => {
    const requestId = randomUUID()
    res.locals.requestId = requestId
    res.set({ [requestIdHeader]: requestId, 'cache-control': 'no-store' })
    const start = performance.now()
    res.once('finish', () => options.log({
      event: 'http.response',
      requestId,
      status: res.statusCode,
      durationMs: Math.round(performance.now() - start),
    }))
    next()
  })

  app.get(healthPaths.live, (_req, res) => {
    res.json(liveHealth.parse({ status: 'ok' }))
  })

  app.get(healthPaths.ready, async (_req, res) => {
    if (await isReady(options.probes, options.shutdown)) {
      res.json(liveHealth.parse({ status: 'ok' }))
    } else {
      res.status(503).json(unavailableHealth.parse({ status: 'unavailable' }))
    }
  })

  app.use((_req, res) => {
    res.status(404).json(apiError.parse({ code: 'NOT_FOUND', message: 'Ruta no encontrada.' }))
  })

  const handleError: ErrorRequestHandler = (_error, _req, res, next) => {
    options.log({ event: 'http.error', requestId: res.locals.requestId, status: 500 })
    if (res.headersSent) {
      next(new Error('La respuesta HTTP ya comenzó.'))
      return
    }
    res.status(500).json(apiError.parse({ code: 'INTERNAL_ERROR', message: 'Error interno.' }))
  }
  app.use(handleError)
  return app
}

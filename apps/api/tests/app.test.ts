import { readFile } from 'node:fs/promises'
import SwaggerParser from '@apidevtools/swagger-parser'
import { healthPaths, liveHealth, openApi, requestIdHeader } from '@cmtv/contracts'
import { CmtvApiError, CmtvClient } from '@cmtv/sdk'
import supertest from 'supertest'
import { describe, expect, it, vi } from 'vitest'
import { loadConfig } from '../src/config.js'
import { createApp } from '../src/http/app.js'
import type { LogEvent } from '../src/http/app.js'

const healthy = async () => {}

describe('bootstrap HTTP', () => {
  it('valida la configuración y omite los valores sensibles de los errores', () => {
    const env = { DATABASE_URL: 'postgresql://localhost/cmtv', REDIS_URL: 'redis://localhost' }
    expect(loadConfig(env)).toMatchObject({ API_HOST: '127.0.0.1', API_PORT: 3000 })
    expect(() => loadConfig({ ...env, API_PORT: '12.4', REDIS_URL: 'https://secret@example.invalid' }))
      .toThrow('Configuración inválida de la API: API_PORT, REDIS_URL')
    expect(() => loadConfig({ ...env, DATABASE_URL: 'postgresql:sin-host' })).toThrow(/DATABASE_URL/)
  })

  it('mantiene liveness y marca readiness como no disponible cuando Redis falla', async () => {
    const redis = vi.fn(async () => { throw new Error('sensitive-auth-value') })
    const app = createApp({ probes: [healthy, redis], shutdown: new AbortController().signal, log: vi.fn() })
    await supertest(app).get(healthPaths.live).expect(200, { status: 'ok' })
    expect(redis).not.toHaveBeenCalled()
    await supertest(app).get(healthPaths.ready).expect(503, { status: 'unavailable' })
    expect(redis).toHaveBeenCalledOnce()
  })

  it('genera un requestId y redacta errores, querystrings y encabezados', async () => {
    const records: LogEvent[] = []
    const app = createApp({ probes: [healthy, healthy], shutdown: new AbortController().signal, log: (entry) => records.push(entry) })
    const route = await supertest(app).get('/unknown?token=query-secret')
      .set(requestIdHeader, 'untrusted-id').set('authorization', 'Bearer credential-secret')
      .expect('cache-control', 'no-store').expect(404, { code: 'NOT_FOUND', message: 'Ruta no encontrada.' })
    expect(route.headers[requestIdHeader]).toMatch(/^[0-9a-f-]{36}$/)
    expect(route.headers['x-powered-by']).toBeUndefined()
    expect(records).toContainEqual(expect.objectContaining({ requestId: route.headers[requestIdHeader], status: 404 }))

    const parse = vi.spyOn(liveHealth, 'parse').mockImplementationOnce(() => { throw new Error('internal-secret') })
    try {
      await supertest(app).get(healthPaths.live)
        .expect(500, { code: 'INTERNAL_ERROR', message: 'Error interno.' })
    } finally {
      parse.mockRestore()
    }
    expect(records).toContainEqual(expect.objectContaining({ event: 'http.error', status: 500 }))
    expect(JSON.stringify(records)).not.toMatch(/secret|untrusted-id/)
  })

  it('responde readiness mientras está activo y deja de hacerlo durante el cierre', async () => {
    const stop = new AbortController()
    const app = createApp({ probes: [healthy, healthy], shutdown: stop.signal, log: vi.fn() })
    await supertest(app).get(healthPaths.ready).expect(200, { status: 'ok' })
    stop.abort()
    await supertest(app).get(healthPaths.ready).expect(503, { status: 'unavailable' })
  })

  it('valida OpenAPI 3.1 y comprueba que el artefacto publicado coincide con el contrato', async () => {
    const artifact = new URL('../../../packages/contracts/openapi/v1.json', import.meta.url)
    const raw = await readFile(artifact, 'utf8')
    expect(raw).toBe(JSON.stringify(openApi(), null, 2) + '\n')
    await expect(SwaggerParser.validate(artifact.pathname)).resolves.toMatchObject({ openapi: '3.1.0' })
  })

  it('usa las rutas y respuestas del contrato desde el SDK', async () => {
    const send = vi.fn<typeof fetch>()
      .mockResolvedValueOnce(Response.json({ status: 'ok' }))
      .mockResolvedValueOnce(Response.json({ status: 'unavailable' }, { status: 503 }))
      .mockResolvedValueOnce(Response.json({ code: 'INTERNAL_ERROR', message: 'Error interno.' }, {
        status: 500,
        headers: { [requestIdHeader]: 'fixture-id' },
      }))
    const sdk = new CmtvClient('https://api.example.invalid', send)
    await expect(sdk.live()).resolves.toEqual({ status: 'ok' })
    expect(send.mock.calls[0]?.[0]).toEqual(new URL(healthPaths.live, 'https://api.example.invalid'))
    await expect(sdk.ready()).resolves.toEqual({ status: 'unavailable' })
    await expect(sdk.live()).rejects.toEqual(expect.objectContaining<CmtvApiError>({
      name: 'CmtvApiError', status: 500, code: 'INTERNAL_ERROR', message: 'Error interno.', requestId: 'fixture-id',
    }))
  })
})

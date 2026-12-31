import { healthPaths } from '@cmtv/contracts'
import supertest from 'supertest'
import { expect, it } from 'vitest'
import { createApp } from '../src/http/app.js'
import { createDependencies } from '../src/infrastructure/dependencies.js'

it('comprueba PostgreSQL migrado y Redis reales, y detecta Redis desconectado', async () => {
  const { DATABASE_URL, REDIS_URL } = process.env
  if (!DATABASE_URL || !REDIS_URL) throw new Error('Se requieren servicios de integración aislados.')
  const dependencies = createDependencies(DATABASE_URL, REDIS_URL)
  const app = createApp({ probes: dependencies.probes, shutdown: new AbortController().signal, log: () => {} })
  try {
    await expect.poll(async () => (await supertest(app).get(healthPaths.ready)).status, { timeout: 5_000 }).toBe(200)
    await dependencies.close()
    await supertest(app).get(healthPaths.ready).expect(503, { status: 'unavailable' })
  } finally {
    await dependencies.close()
  }
})

import { randomUUID } from 'node:crypto'
import type { EventEnvelope } from '@cmtv/contracts'
import { afterAll, describe, expect, it } from 'vitest'
import { appendOutboxEvent, consumeEvent, createDatabase, publishNextEvent } from '../src/index.js'

const url = URL.parse(process.env.DATABASE_URL ?? '')
if (!url || url.protocol !== 'postgresql:' || url.hostname !== '127.0.0.1' ||
  url.pathname !== '/cmtv_test' || url.search) {
  throw new Error('Se requiere la base aislada de pnpm test:db.')
}
const db = createDatabase(url.href)
afterAll(() => db.$disconnect())

function event(): EventEnvelope {
  return {
    eventId: randomUUID(),
    eventType: 'catalog.title.published.v1',
    schemaVersion: 1,
    occurredAt: new Date().toISOString(),
    correlationId: randomUUID(),
    tenantId: randomUUID(),
    payload: { titleId: randomUUID() },
  }
}

describe('Outbox PostgreSQL', () => {
  it('persiste el evento con la transacción de negocio y reintenta una publicación fallida', async () => {
    const message = event()
    await expect(db.$transaction(async (tx) => {
      await appendOutboxEvent(tx, message)
      throw new Error('rollback de negocio')
    })).rejects.toThrow('rollback de negocio')
    expect(await db.outboxEvent.findUnique({ where: { id: message.eventId } })).toBeNull()

    await db.$transaction((tx) => appendOutboxEvent(tx, message))
    await expect(publishNextEvent(db, async () => { throw new Error('publicador no disponible') }))
      .rejects.toThrow('publicador no disponible')
    expect((await db.outboxEvent.findUniqueOrThrow({ where: { id: message.eventId } })).publishedAt).toBeNull()

    const sent: EventEnvelope[] = []
    const publish = async (value: EventEnvelope) => { sent.push(value) }
    const results = await Promise.all([publishNextEvent(db, publish), publishNextEvent(db, publish)])
    expect(results.sort()).toEqual([false, true])
    expect(sent).toEqual([message])
    expect((await db.outboxEvent.findUniqueOrThrow({ where: { id: message.eventId } })).publishedAt).toBeInstanceOf(Date)
  })

  it('deduplica entregas simultáneas y permite reintentar tras revertir el efecto y el recibo', async () => {
    const message = event()
    const effect = { action: 'fixture.outbox.consume', resourceType: 'evento', resourceId: message.eventId, result: 'ok' }
    await expect(consumeEvent(db, 'catalog-index', message, async (tx) => {
      await tx.auditEvent.create({ data: effect })
      throw new Error('rollback de consumidor')
    })).rejects.toThrow('rollback de consumidor')
    expect(await db.auditEvent.count({ where: { resourceId: message.eventId } })).toBe(0)

    const results = await Promise.all(Array.from({ length: 4 }, () => consumeEvent(db, 'catalog-index', message, async (tx) => {
      await tx.auditEvent.create({ data: effect })
    })))
    expect(results.filter(Boolean)).toHaveLength(1)
    expect(await db.auditEvent.count({ where: { resourceId: message.eventId } })).toBe(1)
    expect(await consumeEvent(db, 'another-index', message, async () => {})).toBe(true)
  })
})

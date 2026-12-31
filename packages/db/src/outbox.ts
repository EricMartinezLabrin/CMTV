import { eventEnvelope } from '@cmtv/contracts'
import type { EventEnvelope } from '@cmtv/contracts'
import type { OutboxEvent, Prisma, PrismaClient } from './generated/prisma/client.js'

export async function appendOutboxEvent(tx: Prisma.TransactionClient, input: EventEnvelope) {
  const event = eventEnvelope.parse(input)
  await tx.outboxEvent.create({
    data: {
      id: event.eventId,
      eventType: event.eventType,
      schemaVersion: event.schemaVersion,
      createdAt: new Date(event.occurredAt),
      correlationId: event.correlationId,
      tenantId: event.tenantId ?? null,
      payload: event.payload,
    },
  })
}

// The publisher must confirm durable acceptance before resolving and honor cancellation.
export async function publishNextEvent(
  db: PrismaClient,
  publish: (event: EventEnvelope, signal: AbortSignal) => Promise<void>,
): Promise<boolean> {
  return db.$transaction(async (tx) => {
    const [row] = await tx.$queryRaw<OutboxEvent[]>`
      SELECT * FROM "OutboxEvent"
      WHERE "publishedAt" IS NULL
      ORDER BY "createdAt", "id"
      LIMIT 1 FOR UPDATE SKIP LOCKED
    `
    if (!row) return false

    const event = eventEnvelope.parse({
      eventId: row.id,
      eventType: row.eventType,
      schemaVersion: row.schemaVersion,
      occurredAt: row.createdAt.toISOString(),
      correlationId: row.correlationId ?? row.id,
      tenantId: row.tenantId ?? undefined,
      payload: row.payload,
    })
    await publish(event, AbortSignal.timeout(2_000))
    await tx.outboxEvent.update({ where: { id: row.id }, data: { publishedAt: new Date() } })
    return true
  }, { timeout: 5_000 })
}

export async function consumeEvent(
  db: PrismaClient,
  consumer: string,
  input: EventEnvelope,
  apply: (tx: Prisma.TransactionClient, event: EventEnvelope) => Promise<void>,
): Promise<boolean> {
  const event = eventEnvelope.parse(input)
  if (!/^[a-z0-9][a-z0-9._-]{0,79}$/.test(consumer)) throw new TypeError('Consumidor inválido.')

  return db.$transaction(async (tx) => {
    const receipt = await tx.consumerReceipt.createMany({
      data: [{ eventId: event.eventId, consumer }],
      skipDuplicates: true,
    })
    if (!receipt.count) return false
    await apply(tx, event)
    return true
  })
}

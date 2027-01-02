import { z } from 'zod'

export { apiError, healthPaths, liveHealth, requestIdHeader, unavailableHealth } from './http.js'

export const eventEnvelope = z.strictObject({
  eventId: z.uuid(),
  eventType: z.string().regex(/^[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)+\.v[1-9][0-9]*$/),
  schemaVersion: z.int().positive(),
  occurredAt: z.iso.datetime(),
  correlationId: z.uuid(),
  tenantId: z.uuid().optional(),
  payload: z.record(z.string(), z.json()),
}).refine((event) => event.eventType.endsWith(`.v${event.schemaVersion}`), {
  path: ['schemaVersion'],
  message: 'La versión debe coincidir con el tipo del evento.',
})

export type EventEnvelope = z.infer<typeof eventEnvelope>

export { openApi } from './spec.js'
export * from './identity.js'

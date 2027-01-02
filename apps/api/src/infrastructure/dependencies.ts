import { createDatabase } from '@cmtv/db'
import { Redis } from 'ioredis'

export function createDependencies(databaseUrl: string, redisUrl: string, identityEnabled = false) {
  const db = createDatabase(databaseUrl)
  const redis = new Redis(redisUrl, {
    lazyConnect: true,
    connectTimeout: 2_000,
    commandTimeout: 2_000,
    enableOfflineQueue: false,
    maxRetriesPerRequest: 0,
  })
  void redis.connect().catch(() => {
    // Readiness stays unavailable until Redis reconnects.
  })

  return {
    db,
    probes: [
      async () => {
        await db.$queryRaw`
          SELECT "OutboxEvent"."correlationId", "ConsumerReceipt"."eventId"
          FROM "OutboxEvent" CROSS JOIN "ConsumerReceipt" LIMIT 0
        `
        if (identityEnabled) {
          await db.$queryRaw`
            SELECT "User"."passwordResetRequired", "RefreshSession"."consumedAt",
                   "MfaFactor"."lastStep", "IdentityChallenge"."usedAt", "IdentityThrottle"."expiresAt"
            FROM "User" CROSS JOIN "RefreshSession" CROSS JOIN "MfaFactor"
            CROSS JOIN "IdentityChallenge" CROSS JOIN "IdentityThrottle" LIMIT 0
          `
        }
      },
      async () => {
        if (await redis.ping() !== 'PONG') throw new Error('Redis no respondió a PING.')
      },
    ] as const,
    async close() {
      redis.disconnect()
      await db.$disconnect()
    },
  }
}

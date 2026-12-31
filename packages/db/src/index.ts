import { PrismaPg } from '@prisma/adapter-pg'
import { PrismaClient } from './generated/prisma/client.js'

export function createDatabase(connectionString: string) {
  return new PrismaClient({
    adapter: new PrismaPg({
      connectionString,
      max: 5,
      connectionTimeoutMillis: 2_000,
      statement_timeout: 3_000,
    }),
  })
}

export { appendOutboxEvent, consumeEvent, publishNextEvent } from './outbox.js'
export type { Prisma, PrismaClient } from './generated/prisma/client.js'

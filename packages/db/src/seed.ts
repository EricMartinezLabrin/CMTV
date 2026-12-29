import { PrismaPg } from '@prisma/adapter-pg'
import { PrismaClient } from './generated/prisma/client.js'
import { syntheticSeedTarget } from './seed-target.js'

const client = new PrismaClient({
  adapter: new PrismaPg({
    connectionString: syntheticSeedTarget(process.env.DATABASE_URL, process.env.NODE_ENV),
  }),
})

try {
  await client.$transaction(async (tx) => {
    await tx.tenant.createMany({
      data: { slug: 'cmtv-demo', name: 'CMTV demostración' },
      skipDuplicates: true,
    })
    const tenant = await tx.tenant.findUniqueOrThrow({ where: { slug: 'cmtv-demo' } })

    const planKey = { tenantId: tenant.id, name: 'Streaming demostración' }
    await tx.plan.createMany({ data: { ...planKey, active: false }, skipDuplicates: true })
    const plan = await tx.plan.findUniqueOrThrow({ where: { tenantId_name: planKey } })

    await tx.planVersion.createMany({
      data: {
        tenantId: tenant.id,
        planId: plan.id,
        version: 1,
        mode: 'STREAMING',
        durationDays: 30,
        maxDevices: 2,
        maxStreams: 1,
        maxProfiles: 2,
        maxHeight: 720,
        priceMinor: 0n,
        currency: 'MXN',
        creditCost: 0,
      },
      skipDuplicates: true,
    })

    await tx.catalogTitle.createMany({
      data: {
        id: '00000000-0000-4000-8000-000000000001',
        kind: 'MOVIE',
        name: 'Película sintética de CMTV',
      },
      skipDuplicates: true,
    })
  })
} finally {
  await client.$disconnect()
}

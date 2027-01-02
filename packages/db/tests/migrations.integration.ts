import { randomUUID } from 'node:crypto'
import { Pool } from 'pg'
import { afterAll, describe, expect, it } from 'vitest'

function testDatabase(value: string | undefined, name: string): Pool {
  const url = value && URL.parse(value)
  if (
    !url ||
    url.protocol !== 'postgresql:' ||
    url.hostname !== '127.0.0.1' ||
    url.pathname !== `/${name}` ||
    url.search
  ) {
    throw new Error(`Se requiere la base aislada ${name} configurada por pnpm test:db.`)
  }
  return new Pool({ connectionString: url.href })
}

const clean = testDatabase(process.env.DATABASE_URL, 'cmtv_test')
const snapshot = testDatabase(process.env.TEST_SNAPSHOT_DATABASE_URL, 'cmtv_test_snapshot')

afterAll(async () => {
  await Promise.all([clean.end(), snapshot.end()])
})

describe('Migraciones PostgreSQL', () => {
  it('aplica las migraciones una vez y mantiene el seed inactivo sin duplicados', async () => {
    const applied = await clean.query(`
      SELECT migration_name FROM "_prisma_migrations"
      WHERE finished_at IS NOT NULL ORDER BY migration_name
    `)
    expect(applied.rows.map((row) => row.migration_name)).toEqual([
      '20261229000100_init',
      '20261229000200_integrity',
      '20261231000100_outbox_correlation',
      '20261231000200_identity',
    ])

    const seed = await clean.query(`
      SELECT
        (SELECT count(*)::int FROM "Tenant") AS tenants,
        (SELECT count(*)::int FROM "Plan" WHERE NOT active) AS inactive_plans,
        (SELECT count(*)::int FROM "PlanVersion" WHERE "priceMinor" = 0) AS versions,
        (SELECT count(*)::int FROM "CatalogTitle" WHERE "publishedAt" IS NULL) AS unpublished,
        (SELECT count(*)::int FROM "User") AS users
    `)
    expect(seed.rows).toEqual([{ tenants: 1, inactive_plans: 1, versions: 1, unpublished: 1, users: 0 }])
  })

  it('conserva el instante UTC, las unidades menores y la referencia de la maestra del snapshot', async () => {
    const data = await snapshot.query(`
      SELECT t.slug, t."createdAt", v."priceMinor"::text, a."titleKind", a."activeMaster"
      FROM "PlanVersion" v JOIN "Tenant" t ON t.id = v."tenantId"
      CROSS JOIN "MediaAsset" a WHERE t.slug = 'snapshot-demo'
    `)
    expect(data.rows).toEqual([{
      slug: 'snapshot-demo',
      createdAt: new Date('2026-11-15T12:34:56.789Z'),
      priceMinor: '9007199254740993',
      titleKind: 'MOVIE',
      activeMaster: true,
    }])
    const applied = await snapshot.query(`
      SELECT migration_name FROM "_prisma_migrations" WHERE finished_at IS NOT NULL
      ORDER BY migration_name
    `)
    expect(applied.rows.map((row) => row.migration_name)).toEqual([
      '20261229000100_init',
      '20261229000200_integrity',
      '20261231000100_outbox_correlation',
      '20261231000200_identity',
    ])
  })

  it('rechaza una membresía con un rol de otro tenant', async () => {
    await expect(clean.query(`
      WITH other AS (
        INSERT INTO "Tenant" (id, name, slug, "updatedAt")
        VALUES (gen_random_uuid(), 'Otro laboratorio', 'otro-laboratorio', now()) RETURNING id
      ), role AS (
        INSERT INTO "Role" (id, "tenantId", name)
        SELECT gen_random_uuid(), id, 'Rol de laboratorio' FROM other RETURNING id
      ), member AS (
        INSERT INTO "User" (id, "usernameNormalized", "passwordHash", "updatedAt")
        VALUES (gen_random_uuid(), 'synthetic.invalid', 'fixture-without-credential', now()) RETURNING id
      )
      INSERT INTO "Membership" (id, "tenantId", "roleId", "userId")
      SELECT gen_random_uuid(), t.id, r.id, m.id
      FROM "Tenant" t CROSS JOIN role r CROSS JOIN member m WHERE t.slug = 'cmtv-demo'
    `)).rejects.toMatchObject({ code: '23503', constraint: 'Membership_tenantId_roleId_fkey' })
  })

  it('rechaza un importe negativo en el plan', async () => {
    await expect(clean.query('UPDATE "PlanVersion" SET "priceMinor" = -1')).rejects.toMatchObject({
      code: '23514',
      constraint: 'PlanVersion_bounds_check',
    })
  })

  it('rechaza un activo sin película ni episodio', async () => {
    await expect(clean.query(`
      INSERT INTO "MediaAsset" (id, version) VALUES (gen_random_uuid(), 1)
    `)).rejects.toMatchObject({ code: '23514', constraint: 'MediaAsset_subject_check' })
  })

  it('rechaza un activo asociado al título de una serie', async () => {
    await expect(clean.query(`
      WITH series AS (
        INSERT INTO "CatalogTitle" (id, kind, name, "updatedAt")
        VALUES (gen_random_uuid(), 'SERIES', 'Serie sintética', now()) RETURNING id
      )
      INSERT INTO "MediaAsset" (id, "titleId", "titleKind", version)
      SELECT gen_random_uuid(), id, 'MOVIE', 1 FROM series
    `)).rejects.toMatchObject({ code: '23503', constraint: 'MediaAsset_titleId_titleKind_fkey' })
  })

  it('acepta una sola maestra activa ante dos escrituras concurrentes y permite una versión inactiva', async () => {
    const titleId = randomUUID()
    await clean.query(`
      INSERT INTO "CatalogTitle" (id, kind, name, "updatedAt")
      VALUES ($1, 'MOVIE', 'Segunda muestra sintética', now())
    `, [titleId])

    const insert = (version: number, active: boolean) => clean.query(`
      INSERT INTO "MediaAsset" (id, "titleId", "titleKind", version, "activeMaster")
      VALUES (gen_random_uuid(), $1, 'MOVIE', $2, $3)
    `, [titleId, version, active])
    const contenders = await Promise.allSettled([insert(1, true), insert(2, true)])

    expect(contenders.filter((result) => result.status === 'fulfilled')).toHaveLength(1)
    expect(contenders.find((result) => result.status === 'rejected')).toMatchObject({
      reason: { code: '23505', constraint: 'MediaAsset_active_movie_key' },
    })
    await insert(3, false)
    const versions = await clean.query(
      'SELECT "activeMaster" FROM "MediaAsset" WHERE "titleId" = $1 ORDER BY version',
      [titleId],
    )
    expect(versions.rows).toEqual([{ activeMaster: true }, { activeMaster: false }])
  })
})

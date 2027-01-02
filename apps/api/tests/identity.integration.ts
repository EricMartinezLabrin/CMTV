import { randomBytes, randomUUID } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { mkdtemp, rm, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { accessResponse, identityPaths, mfaResponse, resetResponse } from '@cmtv/contracts'
import { createDatabase } from '@cmtv/db'
import { TOTP, URI } from 'otpauth'
import supertest from 'supertest'
import { afterAll, describe, expect, it } from 'vitest'
import { createApp } from '../src/http/app.js'
import { createIdentityCrypto, hashPassword, hashToken } from '../src/infrastructure/identity-crypto.js'
import { createIdentity } from '../src/infrastructure/identity-service.js'

const url = URL.parse(process.env.DATABASE_URL ?? '')
if (!url || url.protocol !== 'postgresql:' || url.hostname !== '127.0.0.1' ||
  url.pathname !== '/cmtv_test' || url.search) throw new Error('Se requiere la base aislada de pnpm test:db.')

const db = createDatabase(url.href)
const runtimeUrl = URL.parse(process.env.TEST_IDENTITY_DATABASE_URL ?? '')
if (!runtimeUrl || runtimeUrl.origin !== url.origin || runtimeUrl.host !== url.host ||
  runtimeUrl.protocol !== url.protocol || runtimeUrl.pathname !== url.pathname ||
  runtimeUrl.username !== 'cmtv_app' || runtimeUrl.search) throw new Error('Se requiere el rol de API aislado.')
const runtime = createDatabase(runtimeUrl.href)
const crypto = await createIdentityCrypto(randomBytes(32), randomBytes(32))
const agent = supertest(createApp({
  probes: [async () => {}, async () => {}],
  shutdown: new AbortController().signal,
  log: () => {},
  identity: createIdentity(runtime, crypto),
}))
const password = 'clave-sintetica-de-prueba'
const passwordHash = await hashPassword(password)
afterAll(async () => {
  await Promise.all([db.$disconnect(), runtime.$disconnect()])
})

function user(normalized = randomUUID()) {
  return db.user.create({ data: { usernameNormalized: normalized, passwordHash } })
}

function tenant() {
  return db.tenant.create({ data: { slug: randomUUID(), name: 'Laboratorio identidad' } })
}

async function role(userId: string, tenantId: string, name: string, reset = false) {
  if (reset) await db.permission.upsert({
    where: { key: 'account.reset' }, update: {}, create: { key: 'account.reset', description: 'Restablecer cuenta' },
  })
  const item = await db.role.create({ data: {
    tenantId, name, fixed: true, permissions: reset ? { create: { permissionKey: 'account.reset' } } : undefined,
  } })
  await db.membership.create({ data: { tenantId, userId, roleId: item.id } })
}

async function login(username: string, value = password) {
  return accessResponse.parse((await agent.post(identityPaths.login).send({ username, password: value }).expect(200)).body)
}

describe('Identidad sobre PostgreSQL', () => {
  it('aprovisiona con entrada estándar y almacena el segundo factor cifrado', async () => {
    const outputDir = fileURLToPath(new URL('../dist/', import.meta.url))
    const directory = await mkdtemp(join(outputDir, 'cmtv-identity-'))
    const accessFile = join(directory, 'access')
    const mfaFile = join(directory, 'mfa')
    try {
      await writeFile(accessFile, randomBytes(32).toString('hex'), { mode: 0o600 })
      await writeFile(mfaFile, randomBytes(32).toString('hex'), { mode: 0o600 })
      const normalized = randomUUID()
      const output = execFileSync(process.execPath, [
        fileURLToPath(new URL('../dist/provision.js', import.meta.url)), normalized, '--mfa',
      ], {
        input: password,
        encoding: 'utf8',
        timeout: 10_000,
        env: { ...process.env, AUTH_ACCESS_KEY_FILE: accessFile, AUTH_MFA_KEY_FILE: mfaFile },
      })
      const created = await db.user.findUniqueOrThrow({ where: { usernameNormalized: normalized } })
      const [factor, recoveryCodes] = await Promise.all([
        db.mfaFactor.findUniqueOrThrow({ where: { userId: created.id } }),
        db.mfaRecoveryCode.findMany({ where: { userId: created.id } }),
      ])
      expect(created.passwordHash).toMatch(/^\$argon2id\$/)
      const provisioned = JSON.parse(output)
      expect(provisioned.userId).toBe(created.id)
      expect(factor.secretEncrypted).not.toContain(URI.parse(provisioned.uri).secret.base32)
      expect(recoveryCodes.map(({ codeHash }) => codeHash).sort())
        .toEqual(provisioned.recoveryCodes.map(hashToken).sort())
    } finally {
      await rm(directory, { recursive: true })
    }
  })

  it('inicia sesión y usa un error idéntico para credenciales inválidas, cuenta inexistente y administrador sin MFA', async () => {
    const account = await user()
    const denied = await agent.post(identityPaths.login)
      .send({ username: account.usernameNormalized, password: 'clave-invalida' }).expect(401)
    await agent.post(identityPaths.login).send({ username: randomUUID(), password }).expect(401, denied.body)
    const admin = await user()
    await role(admin.id, (await tenant()).id, 'admin')
    await agent.post(identityPaths.login).send({ username: admin.usernameNormalized, password }).expect(401, denied.body)
    const session = await login(account.usernameNormalized.toUpperCase())
    await agent.get(identityPaths.me).set('Authorization', `Bearer ${session.accessToken}`)
      .expect(200, { userId: account.id, username: account.usernameNormalized })
    expect(await db.refreshSession.findUnique({ where: { tokenHash: hashToken(session.refreshToken) } })).not.toBeNull()
  })

  it('rota y, si hay reutilización concurrente, revoca toda la familia y sus accesos', async () => {
    const account = await user()
    const initial = await login(account.usernameNormalized)
    const pair = await Promise.all([1, 2].map(() =>
      agent.post(identityPaths.refresh).send({ refreshToken: initial.refreshToken })))
    expect(pair.map((response) => response.status).sort()).toEqual([200, 401])
    const replacement = accessResponse.parse(pair.find((response) => response.status === 200)?.body)
    await agent.post(identityPaths.refresh).send({ refreshToken: replacement.refreshToken }).expect(401)
    for (const session of [initial, replacement]) {
      await agent.get(identityPaths.me).set('Authorization', `Bearer ${session.accessToken}`).expect(401)
    }
    expect(await db.auditEvent.count({ where: { actorId: account.id, action: 'identity.refresh_reuse' } })).toBe(1)
  })

  it('exige MFA del administrador y bloquea reutilizar TOTP o un código de recuperación', async () => {
    const admin = await user()
    await role(admin.id, (await tenant()).id, 'admin')
    const enrolled = await crypto.createMfa(admin.usernameNormalized)
    await db.mfaFactor.create({ data: { userId: admin.id, secretEncrypted: enrolled.secretEncrypted } })
    await db.mfaRecoveryCode.create({ data: { userId: admin.id, codeHash: hashToken(enrolled.recoveryCodes[0]) } })
    const totp = URI.parse(enrolled.uri)
    if (!(totp instanceof TOTP)) throw new Error('El fixture debe usar TOTP.')
    const challenge = async () => mfaResponse.parse((await agent.post(identityPaths.login)
      .send({ username: admin.usernameNormalized, password }).expect(202)).body).challengeToken
    const code = totp.generate()
    const token = await challenge()
    await agent.post(identityPaths.mfa).send({ challengeToken: token, code }).expect(200)
    await agent.post(identityPaths.mfa).send({ challengeToken: token, code }).expect(401)
    await agent.post(identityPaths.mfa).send({ challengeToken: await challenge(), code }).expect(401)
    await agent.post(identityPaths.mfa).send({ challengeToken: await challenge(), code: enrolled.recoveryCodes[0] }).expect(200)
    await agent.post(identityPaths.mfa).send({ challengeToken: await challenge(), code: enrolled.recoveryCodes[0] }).expect(401)
  })

  it('autoriza restablecimientos por permiso y tenant, revoca sesiones y consume el enlace una sola vez', async () => {
    const owner = await tenant()
    const client = await user()
    const account = await db.account.create({ data: { tenantId: owner.id, userId: client.id } })
    const outsider = await user()
    const operator = await user()
    await role(outsider.id, (await tenant()).id, 'vendedor', true)
    await role(operator.id, owner.id, 'vendedor', true)
    const current = await login(client.usernameNormalized)
    const outside = await login(outsider.usernameNormalized)
    const inside = await login(operator.usernameNormalized)
    const endpoint = identityPaths.reset.replace('{id}', account.id)
    await agent.post(endpoint).set('Authorization', `Bearer ${outside.accessToken}`)
      .send({ identityVerified: true }).expect(403)
    await agent.post(endpoint).set('Authorization', `Bearer ${inside.accessToken}`)
      .send({ identityVerified: false }).expect(400)
    const reset = resetResponse.parse((await agent.post(endpoint)
      .set('Authorization', `Bearer ${inside.accessToken}`).send({ identityVerified: true }).expect(200)).body)
    await agent.get(identityPaths.me).set('Authorization', `Bearer ${current.accessToken}`).expect(401)
    await agent.post(identityPaths.refresh).send({ refreshToken: current.refreshToken }).expect(401)
    await agent.post(identityPaths.login).send({ username: client.usernameNormalized, password }).expect(401)
    const newPassword = 'otra-clave-sintetica-de-prueba'
    const input = { resetToken: reset.resetToken, password: newPassword }
    const results = await Promise.all([1, 2].map(() => agent.post(identityPaths.completeReset).send(input)))
    expect(results.map((response) => response.status).sort()).toEqual([200, 401])
    const replacement = await login(client.usernameNormalized, newPassword)
    await agent.post(identityPaths.logout).send({ refreshToken: replacement.refreshToken }).expect(200)
    await agent.get(identityPaths.me).set('Authorization', `Bearer ${replacement.accessToken}`).expect(401)
    const audit = await db.auditEvent.findFirstOrThrow({ where: { action: 'identity.request_reset', result: 'identity_verified', resourceId: account.id } })
    expect(audit).toMatchObject({ actorId: operator.id, tenantId: owner.id, redactedDetails: null })
  })

  it('limita intentos fallidos en el rango permitido y devuelve Retry-After', async () => {
    const username = randomUUID()
    for (let attempt = 0; attempt < 8; attempt++) {
      await agent.post(identityPaths.login).send({ username, password }).expect(401)
    }
    await agent.post(identityPaths.login).send({ username, password }).expect(429).expect('Retry-After', '300')
  })
})

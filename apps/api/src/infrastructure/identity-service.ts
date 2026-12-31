import { randomUUID } from 'node:crypto'
import type { Prisma, PrismaClient } from '@cmtv/db'
import { IdentityRateLimit } from '../application/identity.js'
import type { Actor, Identity, RequestContext, Session } from '../application/identity.js'
import { hashPassword, hashToken, opaqueToken } from './identity-crypto.js'
import type { IdentityCrypto } from './identity-crypto.js'

const FIVE_MINUTES = 5 * 60_000
const REFRESH_TTL = 30 * 24 * 60 * 60_000
const administrator = new Set(['admin', 'superadmin'])
const resetOperator = new Set([...administrator, 'vendedor'])
type AuthUser = NonNullable<Awaited<ReturnType<typeof userById>>>

function active(user: AuthUser | null): user is AuthUser {
  return user !== null && user.active && (user.account === null || user.account.status === 'ACTIVE')
}

function isAdministrator(user: AuthUser) {
  return user.memberships.some(({ role }) => administrator.has(role.name.toLowerCase()))
}

function needsMfa(user: AuthUser) {
  return user.mfaFactor !== null || isAdministrator(user)
}

async function lockUsers(tx: Prisma.TransactionClient, ...userIds: string[]) {
  for (const userId of [...new Set(userIds)].sort()) {
    await tx.$queryRaw`SELECT id FROM "User" WHERE id = ${userId}::uuid FOR UPDATE`
  }
}

async function userById(tx: Prisma.TransactionClient, id: string) {
  const user = await tx.user.findUnique({
    where: { id }, select: { id: true, usernameNormalized: true, passwordHash: true, active: true, passwordResetRequired: true },
  })
  if (!user) return null
  const account = await tx.account.findUnique({ where: { userId: id }, select: { status: true } })
  const mfaFactor = await tx.mfaFactor.findUnique({ where: { userId: id } })
  const memberships = await tx.membership.findMany({
    where: { userId: id }, include: { role: { include: { permissions: true } } },
  })
  return { ...user, account, mfaFactor, memberships }
}

async function audit(
  tx: Prisma.TransactionClient,
  context: RequestContext,
  action: string,
  result: string,
  options: { actorId?: string; resourceId?: string; tenantId?: string } = {},
) {
  await tx.auditEvent.create({ data: {
    action: `identity.${action}`,
    result,
    resourceType: 'identity',
    resourceId: options.resourceId ?? options.actorId ?? context.requestId,
    actorId: options.actorId,
    tenantId: options.tenantId,
    requestId: context.requestId,
  } })
}

async function rate(db: PrismaClient, key: string, maximum: number, now: Date) {
  const [bucket] = await db.$queryRaw<{ hits: number }[]>`
    INSERT INTO "IdentityThrottle" ("key", "hits", "expiresAt")
    VALUES (${key}, 1, ${new Date(now.getTime() + FIVE_MINUTES)})
    ON CONFLICT ("key") DO UPDATE SET
      "hits" = CASE WHEN "IdentityThrottle"."expiresAt" <= ${now} THEN 1 ELSE LEAST(1000, "IdentityThrottle"."hits" + 1) END,
      "expiresAt" = CASE WHEN "IdentityThrottle"."expiresAt" <= ${now} THEN EXCLUDED."expiresAt" ELSE "IdentityThrottle"."expiresAt" END
    RETURNING "hits"
  `
  if (bucket.hits > maximum) throw new IdentityRateLimit()
}

async function revoke(tx: Prisma.TransactionClient, userId: string, now: Date, familyId?: string) {
  await tx.refreshSession.updateMany({ where: { userId, familyId, revokedAt: null }, data: { revokedAt: now } })
}

async function authorizedUser(tx: Prisma.TransactionClient, actor: Actor, now: Date) {
  const user = await userById(tx, actor.userId)
  if (!active(user) || user.passwordResetRequired) return null
  const current = await tx.refreshSession.findFirst({ where: {
    userId: user.id, familyId: actor.familyId, expiresAt: { gt: now }, revokedAt: null, consumedAt: null,
  } })
  return current && (!needsMfa(user) || current.mfaVerified) ? user : null
}

export function createIdentity(db: PrismaClient, crypto: IdentityCrypto): Identity {
  async function limit(context: RequestContext, scope: string, subject?: string) {
    const now = new Date()
    await rate(db, crypto.rateKey(scope + ':ip', context.ip), 60, now)
    if (subject !== undefined) {
      await rate(db, crypto.rateKey(scope + ':subject', JSON.stringify([context.ip, subject])), 8, now)
    }
    await db.$executeRaw`
      DELETE FROM "IdentityThrottle" WHERE "key" IN (
        SELECT "key" FROM "IdentityThrottle" WHERE "expiresAt" <= ${now}
        ORDER BY "expiresAt" LIMIT 20 FOR UPDATE SKIP LOCKED
      )
    `
  }

  async function issue(
    tx: Prisma.TransactionClient, userId: string, mfaVerified: boolean,
    familyId: string = randomUUID(), expiresAt = new Date(Date.now() + REFRESH_TTL),
  ): Promise<Session> {
    const refreshToken = opaqueToken()
    const accessToken = await crypto.sign({ userId, familyId })
    await tx.refreshSession.create({ data: { userId, familyId, expiresAt, mfaVerified, tokenHash: hashToken(refreshToken) } })
    return { status: 'authenticated', accessToken, refreshToken, expiresIn: 600 }
  }

  return {
    async login(input, context) {
      const usernameNormalized = input.username.toLowerCase()
      await limit(context, 'login', usernameNormalized)
      const candidate = await db.user.findUnique({ where: { usernameNormalized }, select: { id: true, passwordHash: true } })
      const matches = await crypto.verifyPassword(candidate?.passwordHash, input.password)
      if (!candidate || !matches) {
        await audit(db, context, 'login', 'denied')
        return null
      }
      return db.$transaction(async (tx) => {
        await lockUsers(tx, candidate.id)
        const user = await userById(tx, candidate.id)
        if (!active(user) || user.passwordResetRequired || user.passwordHash !== candidate.passwordHash ||
          (needsMfa(user) && !user.mfaFactor)) {
          await audit(tx, context, 'login', 'denied')
          return null
        }
        if (user.mfaFactor) {
          const challengeToken = opaqueToken()
          await tx.identityChallenge.create({ data: {
            tokenHash: hashToken(challengeToken), userId: user.id, kind: 'MFA',
            expiresAt: new Date(Date.now() + FIVE_MINUTES),
          } })
          await audit(tx, context, 'login', 'mfa_required', { actorId: user.id })
          return { status: 'mfa_required', challengeToken }
        }
        await audit(tx, context, 'login', 'ok', { actorId: user.id })
        return issue(tx, user.id, false)
      })
    },
    async verifyMfa(input, context) {
      const tokenHash = hashToken(input.challengeToken)
      await limit(context, 'mfa', tokenHash)
      const found = await db.identityChallenge.findUnique({ where: { tokenHash }, select: { userId: true } })
      if (!found) return null
      await rate(db, crypto.rateKey('mfa:user', found.userId), 16, new Date())
      return db.$transaction(async (tx) => {
        await lockUsers(tx, found.userId)
        const now = new Date()
        const challenge = await tx.identityChallenge.findUnique({ where: { tokenHash } })
        const user = await userById(tx, found.userId)
        if (challenge?.kind !== 'MFA' || challenge.usedAt || challenge.expiresAt <= now ||
          !active(user) || user.passwordResetRequired || !user.mfaFactor) return null

        let valid: boolean
        if (input.code.length === 6) {
          const step = await crypto.totpStep(user.mfaFactor.secretEncrypted, input.code, now)
          valid = step !== null && (user.mfaFactor.lastStep === null || step > user.mfaFactor.lastStep)
          if (valid) await tx.mfaFactor.update({ where: { userId: user.id }, data: { lastStep: step } })
        } else {
          const result = await tx.mfaRecoveryCode.updateMany({
            where: { userId: user.id, codeHash: hashToken(input.code), usedAt: null }, data: { usedAt: now },
          })
          valid = result.count === 1
        }
        await audit(tx, context, 'mfa', valid ? 'ok' : 'denied', { actorId: user.id })
        if (!valid) return null
        await tx.identityChallenge.update({ where: { tokenHash }, data: { usedAt: now } })
        return issue(tx, user.id, true)
      })
    },
    async refresh(token, context) {
      await limit(context, 'refresh')
      const tokenHash = hashToken(token)
      const found = await db.refreshSession.findUnique({ where: { tokenHash }, select: { userId: true } })
      if (!found) return null
      return db.$transaction(async (tx) => {
        await lockUsers(tx, found.userId)
        const now = new Date()
        const current = await tx.refreshSession.findUnique({ where: { tokenHash } })
        if (!current || current.revokedAt || current.expiresAt <= now) return null
        if (current.consumedAt) {
          await revoke(tx, current.userId, now, current.familyId)
          await audit(tx, context, 'refresh_reuse', 'revoked', { actorId: current.userId, resourceId: current.familyId })
          return null
        }
        const user = await userById(tx, current.userId)
        if (!active(user) || user.passwordResetRequired || (needsMfa(user) && !current.mfaVerified)) {
          await revoke(tx, current.userId, now, current.familyId)
          return null
        }
        await tx.refreshSession.update({ where: { tokenHash }, data: { consumedAt: now } })
        await audit(tx, context, 'refresh', 'ok', { actorId: current.userId, resourceId: current.familyId })
        return issue(tx, current.userId, current.mfaVerified, current.familyId, current.expiresAt)
      })
    },
    async logout(token, context) {
      await limit(context, 'logout')
      const current = await db.refreshSession.findUnique({ where: { tokenHash: hashToken(token) } })
      if (!current) return
      await db.$transaction(async (tx) => {
        await lockUsers(tx, current.userId)
        await revoke(tx, current.userId, new Date(), current.familyId)
        await audit(tx, context, 'logout', 'revoked', { actorId: current.userId, resourceId: current.familyId })
      })
    },
    async authenticate(token) {
      const actor = await crypto.verify(token)
      return actor && await authorizedUser(db, actor, new Date()) ? actor : null
    },
    async me(actor) {
      const user = await authorizedUser(db, actor, new Date())
      return user ? { userId: user.id, username: user.usernameNormalized } : null
    },
    async requestReset(actor, accountId, context) {
      await limit(context, 'request-reset', actor.userId)
      const account = await db.account.findUnique({ where: { id: accountId }, select: { userId: true } })
      return db.$transaction(async (tx) => {
        await lockUsers(tx, actor.userId, ...(account ? [account.userId] : []))
        const now = new Date()
        const operator = await authorizedUser(tx, actor, now)
        const target = account && await tx.account.findUnique({ where: { id: accountId } })
        const targetUser = target && target.userId === account?.userId ? await userById(tx, target.userId) : null
        const permitted = target && operator?.memberships.some(({ tenantId, role }) =>
          tenantId === target.tenantId && resetOperator.has(role.name.toLowerCase()) &&
          role.permissions.some(({ permissionKey }) => permissionKey === 'account.reset'))
        if (!permitted || !target || !active(targetUser) || targetUser.id === actor.userId || isAdministrator(targetUser)) {
          await audit(tx, context, 'request_reset', 'denied', { actorId: actor.userId, resourceId: accountId })
          return null
        }
        await tx.user.update({ where: { id: target.userId }, data: { passwordResetRequired: true } })
        await revoke(tx, target.userId, now)
        await tx.identityChallenge.updateMany({ where: { userId: target.userId, usedAt: null }, data: { usedAt: now } })
        const resetToken = opaqueToken()
        const expiresAt = new Date(now.getTime() + 15 * 60_000)
        await tx.identityChallenge.create({ data: { userId: target.userId, kind: 'RESET', tokenHash: hashToken(resetToken), expiresAt } })
        await audit(tx, context, 'request_reset', 'identity_verified', { actorId: actor.userId, tenantId: target.tenantId, resourceId: accountId })
        return { resetToken, expiresAt: expiresAt.toISOString() }
      })
    },
    async completeReset(input, context) {
      const tokenHash = hashToken(input.resetToken)
      await limit(context, 'complete-reset', tokenHash)
      const found = await db.identityChallenge.findUnique({ where: { tokenHash } })
      if (found?.kind !== 'RESET' || found.usedAt || found.expiresAt <= new Date()) return false
      const passwordHash = await hashPassword(input.password)
      return db.$transaction(async (tx) => {
        await lockUsers(tx, found.userId)
        const now = new Date()
        const user = await userById(tx, found.userId)
        const reset = await tx.identityChallenge.findUnique({ where: { tokenHash } })
        if (!active(user) || !user.passwordResetRequired || reset?.kind !== 'RESET' || reset.usedAt || reset.expiresAt <= now) return false
        await tx.user.update({ where: { id: user.id }, data: { passwordHash, passwordResetRequired: false } })
        await tx.identityChallenge.update({ where: { tokenHash }, data: { usedAt: now } })
        await audit(tx, context, 'complete_reset', 'ok', { actorId: user.id })
        return true
      })
    },
  }
}

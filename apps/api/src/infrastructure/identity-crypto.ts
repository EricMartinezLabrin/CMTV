import { createHash, createHmac, randomBytes } from 'node:crypto'
import { readFile } from 'node:fs/promises'
import { hash, verify } from '@node-rs/argon2'
import { CompactEncrypt, SignJWT, compactDecrypt, jwtVerify } from 'jose'
import { Secret, TOTP } from 'otpauth'
import { z } from 'zod'
import type { Actor } from '../application/identity.js'

const actor = z.object({ sub: z.uuid(), sid: z.uuid() })
const jwt = { algorithms: ['HS256'], issuer: 'cmtv', audience: 'cmtv:api', typ: 'at+jwt', maxTokenAge: '10m' }
// @node-rs/argon2 declares Argon2id as ambient const enum value 2.
const passwordOptions = { algorithm: 2 as const, memoryCost: 19_456, timeCost: 2, parallelism: 1 }
const encode = new TextEncoder()

export function opaqueToken() {
  return randomBytes(32).toString('base64url')
}

export function hashToken(value: string) {
  return createHash('sha256').update(value, 'utf8').digest('hex')
}

export function hashPassword(password: string) {
  return hash(password, passwordOptions)
}

export async function readIdentityKey(path: string) {
  const value = (await readFile(path, 'utf8')).trim()
  if (!/^[0-9a-f]{64}$/i.test(value)) throw new Error('Formato inválido de clave de identidad.')
  return Buffer.from(value, 'hex')
}

export async function createIdentityCrypto(signingKey: Buffer, mfaKey: Buffer) {
  if (signingKey.length !== 32 || mfaKey.length !== 32 || signingKey.equals(mfaKey)) {
    throw new Error('Claves de identidad inválidas.')
  }
  const dummyHash = await hashPassword(opaqueToken())
  return {
    async verifyPassword(storedHash: string | undefined, password: string) {
      const usable = storedHash?.startsWith('$argon2id$') ? storedHash : undefined
      const matches = await verify(usable ?? dummyHash, password).catch(async () => {
        await verify(dummyHash, password)
        return false
      })
      return Boolean(usable && matches)
    },
    async sign(session: Actor) {
      return new SignJWT({ sid: session.familyId })
        .setProtectedHeader({ alg: 'HS256', typ: jwt.typ }).setIssuer(jwt.issuer)
        .setAudience(jwt.audience).setSubject(session.userId).setIssuedAt().setExpirationTime(jwt.maxTokenAge)
        .sign(signingKey)
    },
    async verify(token: string): Promise<Actor | null> {
      try {
        const { payload } = await jwtVerify(token, signingKey, { ...jwt, requiredClaims: ['iat', 'exp', 'sub', 'sid'] })
        const claims = actor.parse(payload)
        return { userId: claims.sub, familyId: claims.sid }
      } catch {
        return null
      }
    },
    rateKey(scope: string, value: string) {
      return createHmac('sha256', signingKey).update(`cmtv-rate:${scope}:${value}`).digest('hex')
    },
    async createMfa(username: string) {
      const secret = new Secret({ size: 20 })
      const factor = new TOTP({ issuer: 'CMTV', label: username, secret })
      const secretEncrypted = await new CompactEncrypt(encode.encode(secret.base32))
        .setProtectedHeader({ alg: 'dir', enc: 'A256GCM' }).encrypt(mfaKey)
      return {
        secretEncrypted,
        uri: factor.toString(),
        recoveryCodes: Array.from({ length: 8 }, () => randomBytes(16).toString('base64url')),
      }
    },
    async totpStep(secretEncrypted: string, code: string, now: Date) {
      const { plaintext } = await compactDecrypt(secretEncrypted, mfaKey, {
        keyManagementAlgorithms: ['dir'], contentEncryptionAlgorithms: ['A256GCM'],
      })
      const factor = new TOTP({ secret: Secret.fromBase32(new TextDecoder().decode(plaintext)) })
      const delta = factor.validate({ token: code, timestamp: now.getTime(), window: 1 })
      return delta === null ? null : Math.floor(now.getTime() / 30_000) + delta
    },
  }
}

export type IdentityCrypto = Awaited<ReturnType<typeof createIdentityCrypto>>

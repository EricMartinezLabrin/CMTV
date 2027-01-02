import { randomUUID } from 'node:crypto'
import { newPassword, username } from '@cmtv/contracts'
import { createDatabase } from '@cmtv/db'
import { loadConfig } from './config.js'
import { createIdentityCrypto, hashPassword, hashToken, readIdentityKey } from './infrastructure/identity-crypto.js'
import type { IdentityCrypto } from './infrastructure/identity-crypto.js'

async function provision() {
  const [login, factor, ...extra] = process.argv.slice(2)
  if (extra.length || (factor !== undefined && factor !== '--mfa')) throw new Error('Argumentos inválidos.')
  const normalized = username.parse(login).toLowerCase()
  const config = loadConfig(process.env)
  let input = ''
  process.stdin.setEncoding('utf8')
  for await (const chunk of process.stdin) {
    input += chunk
    if (input.length > 130) throw new Error('Contraseña demasiado larga.')
  }
  const passwordHash = await hashPassword(newPassword.parse(input.replace(/\r?\n$/, '')))
  let mfa: Awaited<ReturnType<IdentityCrypto['createMfa']>> | undefined
  if (factor) {
    if (!config.AUTH_ACCESS_KEY_FILE || !config.AUTH_MFA_KEY_FILE) throw new Error('Faltan claves de identidad.')
    const crypto = await createIdentityCrypto(await readIdentityKey(config.AUTH_ACCESS_KEY_FILE), await readIdentityKey(config.AUTH_MFA_KEY_FILE))
    mfa = await crypto.createMfa(normalized)
  }
  const db = createDatabase(config.DATABASE_URL)
  try {
    const user = await db.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: { usernameNormalized: normalized, passwordHash },
        select: { id: true },
      })
      if (mfa) {
        await tx.mfaFactor.create({ data: { userId: user.id, secretEncrypted: mfa.secretEncrypted } })
        await tx.mfaRecoveryCode.createMany({
          data: mfa.recoveryCodes.map((code) => ({ userId: user.id, codeHash: hashToken(code) })),
        })
      }
      await tx.auditEvent.create({ data: {
        action: 'identity.provision_local', resourceType: 'identity', resourceId: user.id,
        requestId: randomUUID(), result: 'ok',
      } })
      return user
    })
    console.log(JSON.stringify(mfa ? { userId: user.id, uri: mfa.uri, recoveryCodes: mfa.recoveryCodes } : { userId: user.id }))
  } finally {
    await db.$disconnect()
  }
}

void provision().catch(() => {
  console.error('No se pudo aprovisionar la identidad. Revisa usuario, entrada estándar, configuración y permisos.')
  process.exitCode = 1
})

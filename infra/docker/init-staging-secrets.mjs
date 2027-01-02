import { createHash, randomBytes, randomUUID } from 'node:crypto'
import { existsSync, linkSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs'

const credentials = '/run/cmtv-secrets'
const postgres = '/run/cmtv-data/postgres/18/docker/PG_VERSION'
const redis = '/run/cmtv-data/redis/appendonlydir'
const roles = ['postgres-owner', 'postgres-app', 'redis']

// Publish an entire file atomically and preserve any credential another invocation saved.
function publishFile(path, value) {
  if (existsSync(path)) return
  const temporary = `${path}.${randomUUID()}.tmp`
  writeFileSync(temporary, value, { mode: 0o444, flag: 'wx' })
  try {
    linkSync(temporary, path)
  } catch (error) {
    if (error.code !== 'EEXIST') throw error
  } finally {
    unlinkSync(temporary)
  }
}

const hasData = existsSync(postgres) || existsSync(redis)
const passwords = {}
for (const role of roles) {
  const path = `${credentials}/${role}/password`
  if (hasData && !existsSync(path)) {
    throw new Error('Hay datos de staging y falta un volumen de credenciales. Restaura el volumen antes de arrancar.')
  }
  publishFile(path, randomBytes(32).toString('hex'))
  const password = readFileSync(path, 'utf8')
  if (!/^[0-9a-f]{64}$/.test(password)) throw new Error('Una credencial de staging tiene un formato inválido.')
  passwords[role] = password
}

const redisHash = createHash('sha256').update(passwords.redis).digest('hex')
const acl = `user default on #${redisHash} +ping +info +select +client|setinfo +client|setname\n`
const aclPath = `${credentials}/redis/users.acl`
publishFile(aclPath, acl)
if (readFileSync(aclPath, 'utf8') !== acl) throw new Error('La ACL existente no coincide con la credencial de Redis.')

// Never replace identity keys on an existing database. Restore or provision them explicitly.
for (const name of ['auth-access-key', 'auth-mfa-key']) {
  const path = `${credentials}/postgres-app/${name}`
  if (hasData && !existsSync(path)) {
    throw new Error('Falta una clave de identidad con datos existentes. Restaura o aprovisiona las claves.')
  }
  publishFile(path, randomBytes(32).toString('hex'))
  if (!/^[0-9a-f]{64}$/.test(readFileSync(path, 'utf8'))) {
    throw new Error('Una clave de identidad tiene un formato inválido.')
  }
}

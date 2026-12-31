import { readFileSync } from 'node:fs'

function secret(name) {
  const value = readFileSync(`/run/cmtv-secrets/${name}/password`, 'utf8').trimEnd()
  if (!/^[0-9a-f]{64}$/i.test(value)) {
    throw new Error(`El secreto ${name} debe contener 64 caracteres hexadecimales.`)
  }
  return value
}

if (process.env.CMTV_WITH_REDIS === '1') {
  process.env.DATABASE_URL = `postgresql://cmtv_app:${secret('postgres-app')}@postgres:5432/cmtv_staging`
  process.env.REDIS_URL = `redis://default:${secret('redis')}@redis:6379`
} else {
  process.env.DATABASE_URL = `postgresql://cmtv:${secret('postgres-owner')}@postgres:5432/cmtv_staging`
}

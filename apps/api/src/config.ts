import { z } from 'zod'

const runtimeConfig = z.object({
  API_HOST: z.union([z.ipv4(), z.ipv6()]).default('127.0.0.1'),
  API_PORT: z.string().regex(/^\d{1,5}$/).transform(Number).pipe(z.int().min(1).max(65_535)).default(3000),
  DATABASE_URL: z.url({ protocol: /^postgres(?:ql)?$/, hostname: /.+/ }),
  REDIS_URL: z.url({ protocol: /^rediss?$/, hostname: /.+/ }),
})

export class ConfigError extends Error {}

export function loadConfig(env: NodeJS.ProcessEnv) {
  const result = runtimeConfig.safeParse(env)
  if (!result.success) {
    const keys = [...new Set(result.error.issues.map((issue) => issue.path[0]))]
    throw new ConfigError(`Configuración inválida de la API: ${keys.join(', ')}`)
  }
  return result.data
}

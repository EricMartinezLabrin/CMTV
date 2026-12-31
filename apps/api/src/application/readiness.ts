import { setTimeout } from 'node:timers/promises'

export type ReadinessProbe = () => Promise<void>

export async function isReady(probes: readonly ReadinessProbe[], signal: AbortSignal): Promise<boolean> {
  if (signal.aborted) return false

  const done = new AbortController()
  const deadline = setTimeout(4_000, false, { signal: AbortSignal.any([signal, done.signal]), ref: false })
    .catch(() => false)
  const checks = Promise.allSettled(probes.map(async (probe) => probe()))
    .then((results) => results.every((result) => result.status === 'fulfilled'))
  try {
    return await Promise.race([checks, deadline]) && !signal.aborted
  } finally {
    done.abort()
  }
}

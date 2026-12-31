import { z } from 'zod'

export const requestIdHeader = 'x-request-id'
export const healthPaths = {
  live: '/v1/health/live',
  ready: '/v1/health/ready',
} as const

export const liveHealth = z.strictObject({ status: z.literal('ok') })
export const unavailableHealth = z.strictObject({ status: z.literal('unavailable') })
export const apiError = z.strictObject({
  code: z.string().min(1),
  message: z.string().min(1),
})

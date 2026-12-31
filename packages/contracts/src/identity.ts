import { z } from 'zod'

export const identityPaths = {
  login: '/v1/auth/login',
  mfa: '/v1/auth/mfa/verify',
  refresh: '/v1/auth/refresh',
  logout: '/v1/auth/logout',
  me: '/v1/auth/me',
  reset: '/v1/admin/accounts/{id}/reset-password',
  completeReset: '/v1/auth/reset-password',
} as const

export const username = z.string().min(1).max(64).regex(/^[a-zA-Z0-9._-]+$/)
export const newPassword = z.string().min(12).max(128)
const opaqueToken = z.string().regex(/^[A-Za-z0-9_-]{43}$/)
export const loginInput = z.strictObject({ username, password: z.string().min(1).max(128) })
export const refreshInput = z.strictObject({ refreshToken: opaqueToken })
export const mfaInput = z.strictObject({
  challengeToken: opaqueToken,
  code: z.string().regex(/^(?:[0-9]{6}|[A-Za-z0-9_-]{22})$/),
})
export const resetInput = z.strictObject({ identityVerified: z.literal(true) })
export const completeResetInput = z.strictObject({ resetToken: opaqueToken, password: newPassword })
export const okResponse = z.strictObject({ status: z.literal('ok') })
export const accessResponse = z.strictObject({
  status: z.literal('authenticated'),
  accessToken: z.string().min(1),
  refreshToken: opaqueToken,
  expiresIn: z.literal(600),
})
export const mfaResponse = z.strictObject({ status: z.literal('mfa_required'), challengeToken: opaqueToken })
export const resetResponse = z.strictObject({ resetToken: opaqueToken, expiresAt: z.iso.datetime() })
export const identityResponse = z.strictObject({ userId: z.uuid(), username })

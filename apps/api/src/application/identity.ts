import type { z } from 'zod'
import type {
  accessResponse, completeResetInput, identityResponse, loginInput, mfaInput, mfaResponse, resetResponse,
} from '@cmtv/contracts'

export type Actor = { userId: string; familyId: string }
export type LoginInput = z.infer<typeof loginInput>
export type MfaInput = z.infer<typeof mfaInput>
export type CompleteResetInput = z.infer<typeof completeResetInput>
export type Session = z.infer<typeof accessResponse>
export type MfaChallenge = z.infer<typeof mfaResponse>
export type ResetChallenge = z.infer<typeof resetResponse>
export type IdentityProfile = z.infer<typeof identityResponse>
export type RequestContext = { requestId: string; ip: string }

export class IdentityRateLimit extends Error {}

export interface Identity {
  login(input: LoginInput, context: RequestContext): Promise<Session | MfaChallenge | null>
  verifyMfa(input: MfaInput, context: RequestContext): Promise<Session | null>
  refresh(token: string, context: RequestContext): Promise<Session | null>
  logout(token: string, context: RequestContext): Promise<void>
  authenticate(token: string): Promise<Actor | null>
  me(actor: Actor): Promise<IdentityProfile | null>
  requestReset(actor: Actor, accountId: string, context: RequestContext): Promise<ResetChallenge | null>
  completeReset(input: CompleteResetInput, context: RequestContext): Promise<boolean>
}

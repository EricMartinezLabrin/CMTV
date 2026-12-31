import {
  accessResponse, apiError, completeResetInput, identityPaths, identityResponse, loginInput, mfaInput,
  mfaResponse, okResponse, refreshInput, resetInput, resetResponse,
} from '@cmtv/contracts'
import express from 'express'
import type { Express, Request, Response } from 'express'
import { z } from 'zod'
import type { Identity } from '../application/identity.js'

const json = express.json({ limit: '4kb', inflate: false })
const authenticationError = { code: 'AUTHENTICATION_FAILED', message: 'Credenciales o sesión inválidas.' }

function invalid(res: Response) {
  res.status(400).json(apiError.parse({ code: 'INVALID_REQUEST', message: 'Solicitud inválida.' }))
}

function context(req: Request, res: Response) {
  return { requestId: res.locals.requestId as string, ip: req.ip ?? req.socket.remoteAddress ?? 'unknown' }
}

function unauthorized(res: Response) {
  res.set('WWW-Authenticate', 'Bearer').status(401).json(apiError.parse(authenticationError))
}

async function actorFrom(identity: Identity, req: Request) {
  const header = req.get('authorization')
  const token = header?.match(/^Bearer ([A-Za-z0-9._-]{1,2048})$/i)?.[1]
  return token ? identity.authenticate(token) : null
}

export function registerIdentity(app: Express, identity?: Identity) {
  const resetPath = identityPaths.reset.replace('{id}', ':id')
  if (!identity) {
    app.post([identityPaths.login, identityPaths.mfa, identityPaths.refresh, identityPaths.logout,
      identityPaths.completeReset, resetPath], (_req, res) => unavailable(res))
    app.get(identityPaths.me, (_req, res) => unavailable(res))
    return
  }

  app.post(identityPaths.login, json, async (req, res) => {
    const body = loginInput.safeParse(req.body)
    if (!body.success) return invalid(res)
    const result = await identity.login(body.data, context(req, res))
    if (!result) return unauthorized(res)
    if (result.status === 'mfa_required') res.status(202).json(mfaResponse.parse(result))
    else res.json(accessResponse.parse(result))
  })

  app.post(identityPaths.mfa, json, async (req, res) => {
    const body = mfaInput.safeParse(req.body)
    if (!body.success) return invalid(res)
    const result = await identity.verifyMfa(body.data, context(req, res))
    if (!result) return unauthorized(res)
    res.json(accessResponse.parse(result))
  })

  app.post(identityPaths.refresh, json, async (req, res) => {
    const body = refreshInput.safeParse(req.body)
    if (!body.success) return invalid(res)
    const result = await identity.refresh(body.data.refreshToken, context(req, res))
    if (!result) return unauthorized(res)
    res.json(accessResponse.parse(result))
  })

  app.post(identityPaths.logout, json, async (req, res) => {
    const body = refreshInput.safeParse(req.body)
    if (!body.success) return invalid(res)
    await identity.logout(body.data.refreshToken, context(req, res))
    res.json(okResponse.parse({ status: 'ok' }))
  })

  app.get(identityPaths.me, async (req, res) => {
    const actor = await actorFrom(identity, req)
    const result = actor && await identity.me(actor)
    if (!result) return unauthorized(res)
    res.json(identityResponse.parse(result))
  })

  app.post(resetPath, json, async (req, res) => {
    const actor = await actorFrom(identity, req)
    if (!actor) return unauthorized(res)
    const body = resetInput.safeParse(req.body)
    const accountId = z.uuid().safeParse(req.params.id)
    if (!body.success || !accountId.success) return invalid(res)
    const result = await identity.requestReset(actor, accountId.data, context(req, res))
    if (!result) {
      res.status(403).json(apiError.parse({ code: 'FORBIDDEN', message: 'Operación no autorizada.' }))
      return
    }
    res.json(resetResponse.parse(result))
  })

  app.post(identityPaths.completeReset, json, async (req, res) => {
    const body = completeResetInput.safeParse(req.body)
    if (!body.success) return invalid(res)
    const result = await identity.completeReset(body.data, context(req, res))
    if (!result) return unauthorized(res)
    res.json(okResponse.parse({ status: 'ok' }))
  })
}

function unavailable(res: Response) {
  res.status(503).json(apiError.parse({ code: 'AUTH_UNAVAILABLE', message: 'Identidad no disponible.' }))
}

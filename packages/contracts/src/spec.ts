import { z } from 'zod'
import { apiError, healthPaths, liveHealth, requestIdHeader, unavailableHealth } from './http.js'
import {
  accessResponse, completeResetInput, identityPaths, identityResponse, loginInput, mfaInput, mfaResponse,
  okResponse, refreshInput, resetInput, resetResponse,
} from './identity.js'

function schemaDocument(schema: z.ZodType) {
  const json = z.toJSONSchema(schema)
  delete json.$schema
  return json
}

function response(description: string, schema: z.ZodType) {
  return {
    description,
    headers: {
      [requestIdHeader]: {
        description: 'Identificador de la petición generado por la API.',
        schema: { type: 'string', format: 'uuid' },
      },
    },
    content: { 'application/json': { schema: schemaDocument(schema) } },
  }
}

export function openApi() {
  const internalError = response('Error interno', apiError)
  const errors = {
    401: response('Credenciales o sesión inválidas', apiError),
    500: internalError,
    503: response('Identidad no disponible', apiError),
  }
  const authenticated = [{ bearerAuth: [] }]
  function post(operationId: string, input: z.ZodType, responses: Record<number, ReturnType<typeof response>>) {
    return {
      operationId,
      requestBody: { required: true, content: { 'application/json': { schema: schemaDocument(input) } } },
      responses: {
        ...errors,
        400: response('Solicitud inválida', apiError),
        413: response('Cuerpo demasiado grande', apiError),
        429: response('Límite de intentos', apiError),
        ...responses,
      },
    }
  }
  const session = response('Sesión autenticada', accessResponse)
  return {
    openapi: '3.1.0',
    info: { title: 'CMTV API', version: '1.0.0' },
    components: { securitySchemes: { bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' } } },
    paths: {
      [healthPaths.live]: {
        get: {
          operationId: 'getLiveness',
          summary: 'Comprueba que el proceso HTTP responde',
          responses: { 200: response('Proceso activo', liveHealth), 500: internalError },
        },
      },
      [healthPaths.ready]: {
        get: {
          operationId: 'getReadiness',
          summary: 'Comprueba el esquema requerido de PostgreSQL y la conexión con Redis',
          responses: {
            200: response('Disponible', liveHealth),
            503: response('Temporalmente no disponible', unavailableHealth),
            500: internalError,
          },
        },
      },
      [identityPaths.login]: { post: post('login', loginInput, {
        200: session, 202: response('Se requiere un segundo factor', mfaResponse),
      }) },
      [identityPaths.mfa]: { post: post('verifyMfa', mfaInput, { 200: session }) },
      [identityPaths.refresh]: { post: post('refreshSession', refreshInput, { 200: session }) },
      [identityPaths.logout]: { post: post('logout', refreshInput, { 200: response('Sesión cerrada', okResponse) }) },
      [identityPaths.me]: { get: {
        operationId: 'getIdentity',
        security: authenticated,
        responses: { ...errors, 200: response('Identidad autenticada', identityResponse) },
      } },
      [identityPaths.reset]: { post: {
        ...post('requestPasswordReset', resetInput, {
          200: response('Credencial temporal emitida', resetResponse),
          403: response('Operación no autorizada', apiError),
        }),
        security: authenticated,
        parameters: [{ name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } }],
      } },
      [identityPaths.completeReset]: { post: post('completePasswordReset', completeResetInput, {
        200: response('Contraseña actualizada', okResponse),
      }) },
    },
  }
}

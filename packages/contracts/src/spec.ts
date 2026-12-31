import { z } from 'zod'
import { apiError, healthPaths, liveHealth, requestIdHeader, unavailableHealth } from './http.js'

function response(description: string, schema: z.ZodType) {
  const json = z.toJSONSchema(schema)
  delete json.$schema

  return {
    description,
    headers: {
      [requestIdHeader]: {
        description: 'Identificador de la petición generado por la API.',
        schema: { type: 'string', format: 'uuid' },
      },
    },
    content: { 'application/json': { schema: json } },
  }
}

export function openApi() {
  const internalError = response('Error interno', apiError)
  return {
    openapi: '3.1.0',
    info: { title: 'CMTV API', version: '1.0.0' },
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
    },
  }
}

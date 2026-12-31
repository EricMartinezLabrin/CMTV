import { apiError, healthPaths, liveHealth, requestIdHeader, unavailableHealth } from '@cmtv/contracts'

export class CmtvApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    readonly requestId: string | null,
    message: string,
  ) {
    super(message)
    this.name = 'CmtvApiError'
  }
}

export class CmtvClient {
  private readonly origin: string

  constructor(baseUrl: string | URL, private readonly send: typeof fetch = fetch) {
    const url = new URL(baseUrl)
    if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password ||
      url.pathname !== '/' || url.search || url.hash) {
      throw new TypeError('Se requiere el origen HTTP de la API.')
    }
    this.origin = url.origin
  }

  async live(signal?: AbortSignal) {
    const response = await this.request(healthPaths.live, signal)
    return liveHealth.parse(await response.json())
  }

  async ready(signal?: AbortSignal) {
    const response = await this.request(healthPaths.ready, signal)
    const body: unknown = await response.json()
    return response.status === 503 ? unavailableHealth.parse(body) : liveHealth.parse(body)
  }

  private async request(path: string, signal?: AbortSignal) {
    const response = await this.send(new URL(path, this.origin), {
      headers: { accept: 'application/json' },
      signal,
    })
    if (response.status === 200 || (path === healthPaths.ready && response.status === 503)) {
      return response
    }

    const payload = apiError.safeParse(await response.json().catch(() => undefined))
    throw new CmtvApiError(
      response.status,
      payload.success ? payload.data.code : 'UNEXPECTED_RESPONSE',
      response.headers.get(requestIdHeader),
      payload.success ? payload.data.message : 'Respuesta inesperada de CMTV.',
    )
  }
}

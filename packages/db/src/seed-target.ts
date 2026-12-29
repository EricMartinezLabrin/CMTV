export function syntheticSeedTarget(databaseUrl: string | undefined, nodeEnv: string | undefined): string {
  if (nodeEnv === 'production' || !databaseUrl) {
    throw new Error('El seed sintético requiere una base local de desarrollo o prueba.')
  }

  const url = URL.parse(databaseUrl)
  if (
    !url ||
    !['postgres:', 'postgresql:'].includes(url.protocol) ||
    !['127.0.0.1', 'localhost', '[::1]'].includes(url.hostname) ||
    !['/cmtv_dev', '/cmtv_test'].includes(url.pathname) ||
    url.search ||
    url.hash
  ) {
    throw new Error('El seed sintético requiere una base local de desarrollo o prueba.')
  }

  return databaseUrl
}

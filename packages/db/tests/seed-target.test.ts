import { describe, expect, it } from 'vitest'
import { syntheticSeedTarget } from '../src/seed-target.js'

describe('Destino del seed sintético', () => {
  it.each([
    'postgresql://127.0.0.1:5432/cmtv_dev',
    'postgres://localhost:5432/cmtv_test',
    'postgresql://[::1]:5432/cmtv_test',
  ])('acepta una base local de desarrollo o prueba (%s)', (url) => {
    expect(syntheticSeedTarget(url, 'development')).toBe(url)
  })

  it.each([
    undefined,
    'no es una URL',
    'postgresql://db.example.invalid/cmtv_dev',
    'postgresql://127.0.0.1/cmtv',
    'postgresql://127.0.0.1/cmtv_dev?host=db.example.invalid',
    'postgresql://127.0.0.1/cmtv_dev?database=cmtv',
    'https://localhost/cmtv_dev',
  ])('rechaza un destino fuera del entorno sintético (%s)', (url) => {
    expect(() => syntheticSeedTarget(url, undefined)).toThrow(/base local/)
  })

  it('rechaza el seed con NODE_ENV de producción', () => {
    expect(() => syntheticSeedTarget('postgresql://localhost/cmtv_dev', 'production')).toThrow(
      /base local/,
    )
  })
})

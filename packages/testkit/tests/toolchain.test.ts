import { isAbsolute, parse } from 'node:path'
import { describe, expect, it } from 'vitest'
import { fixturePath } from '../fixtures/toolchain.js'

describe('Toolchain del workspace', () => {
  it('resuelve importaciones ESM de TypeScript con extensión de salida .js', () => {
    expect(isAbsolute(fixturePath)).toBe(true)
    expect(parse(fixturePath).name).toBe('toolchain')
  })
})

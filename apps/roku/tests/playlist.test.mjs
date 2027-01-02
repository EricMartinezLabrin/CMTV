import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { test } from 'node:test'
import { fileURLToPath } from 'node:url'

test('el parser BrightScript valida las listas y limita los formatos y el transporte', () => {
  const parser = fileURLToPath(new URL('../source/Playlist.brs', import.meta.url))
  const deepLink = fileURLToPath(new URL('../source/DeepLink.brs', import.meta.url))
  const session = fileURLToPath(new URL('../source/Session.brs', import.meta.url))
  const scene = fileURLToPath(new URL('../components/PlayerScene.brs', import.meta.url))
  const suite = fileURLToPath(new URL('./PlaylistTests.brs', import.meta.url))
  const result = spawnSync('brs', [parser, deepLink, session, scene, suite], {
    cwd: fileURLToPath(new URL('./', import.meta.url)),
    encoding: 'utf8',
    timeout: 15000,
  })

  assert.ifError(result.error)
  const output = result.stdout + result.stderr
  assert.equal(result.status, 0, output)
  assert.doesNotMatch(output, /FAIL:/)
  assert.match(output, /CMTV playlist tests passed/)
})

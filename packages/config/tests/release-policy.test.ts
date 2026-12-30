import { describe, expect, it } from 'vitest'
import {
  isReleaseFeatureEnabled,
  type ReleaseEvidence,
  type ReleaseFeature,
  type ReleaseTarget,
} from '../src/release-policy.js'

function evidence(...values: ReleaseEvidence[]): ReadonlySet<ReleaseEvidence> {
  return new Set(values)
}

const allEvidence = evidence(
  'catalogRights',
  'rokuBetaApproved',
  'rokuStoreCertified',
  'rokuPayApproved',
  'externalPlayerApproved',
  'pairingApproved',
  'adsApproved',
  'adultCatalogApproved',
  'brandRights',
  'tmdbLicense',
  'tmdbAttributionVerified',
  'cdnContractApproved',
  'cdnPrivatePlaybackVerified',
)

describe('Flags de publicación', () => {
  it('exige el flag explícito aunque estén verificadas las condiciones de publicación', () => {
    expect(isReleaseFeatureEnabled('lab', 'syntheticPlayback', false, evidence())).toBe(false)
    expect(isReleaseFeatureEnabled('rokuStore', 'commercialPlayback', false, allEvidence)).toBe(false)
  })

  it('distingue el laboratorio, la beta y la tienda de Roku', () => {
    expect(isReleaseFeatureEnabled('lab', 'syntheticPlayback', true, evidence())).toBe(true)
    expect(isReleaseFeatureEnabled('rokuBeta', 'syntheticPlayback', true, evidence())).toBe(false)
    expect(isReleaseFeatureEnabled('rokuBeta', 'syntheticPlayback', true, evidence('rokuBetaApproved'))).toBe(true)
    expect(isReleaseFeatureEnabled('rokuBeta', 'commercialPlayback', true, allEvidence)).toBe(false)
    expect(isReleaseFeatureEnabled('rokuStore', 'commercialPlayback', true, evidence('rokuBetaApproved'))).toBe(false)
    expect(isReleaseFeatureEnabled('rokuStore', 'commercialPlayback', true, allEvidence)).toBe(true)
  })

  it.each(['commercialPlayback', 'externalPlayer', 'rokuPay', 'ads', 'whiteLabel', 'tmdb', 'commercialCdn'] as const)(
    'exige evidencia adicional a la certificación general para %s en Roku',
    (feature) => {
      expect(isReleaseFeatureEnabled('rokuStore', feature, true, evidence('rokuStoreCertified'))).toBe(false)
      expect(isReleaseFeatureEnabled('rokuStore', feature, true, allEvidence)).toBe(true)
    },
  )

  it.each(['externalCheckout', 'offDevicePairing', 'adultCatalog'] as const)(
    'mantiene %s deshabilitada en Roku incluso con otras aprobaciones registradas',
    (feature) => {
      expect(isReleaseFeatureEnabled('rokuStore', feature, true, allEvidence)).toBe(false)
    },
  )

  it('mantiene el checkout externo al cliente final deshabilitado en la web', () => {
    expect(isReleaseFeatureEnabled('web', 'externalCheckout', true, allEvidence)).toBe(false)
  })

  it('permite vinculación web cuando el canal y su flujo están aprobados', () => {
    expect(isReleaseFeatureEnabled('web', 'offDevicePairing', true, evidence())).toBe(false)
    expect(isReleaseFeatureEnabled('web', 'offDevicePairing', true, evidence('pairingApproved'))).toBe(true)
  })

  it('requiere licencia y atribución de TMDB', () => {
    expect(isReleaseFeatureEnabled('web', 'tmdb', true, evidence('tmdbLicense'))).toBe(false)
    expect(isReleaseFeatureEnabled('web', 'tmdb', true, evidence('tmdbAttributionVerified'))).toBe(false)
    expect(isReleaseFeatureEnabled('web', 'tmdb', true, allEvidence)).toBe(true)
  })

  it('deshabilita CDN si se revoca la evidencia del origen privado y la caché protegida', () => {
    const approvals = new Set<ReleaseEvidence>(allEvidence)
    expect(isReleaseFeatureEnabled('web', 'commercialCdn', true, approvals)).toBe(true)
    approvals.delete('cdnPrivatePlaybackVerified')
    expect(isReleaseFeatureEnabled('web', 'commercialCdn', true, approvals)).toBe(false)
  })

  it('rechaza plataformas y funciones desconocidas', () => {
    expect(isReleaseFeatureEnabled('androidStore' as ReleaseTarget, 'commercialPlayback', true, allEvidence)).toBe(false)
    expect(isReleaseFeatureEnabled('constructor' as ReleaseTarget, 'commercialPlayback', true, allEvidence)).toBe(false)
    expect(isReleaseFeatureEnabled('web', 'constructor' as ReleaseFeature, true, allEvidence)).toBe(false)
  })
})

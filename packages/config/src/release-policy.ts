export type ReleaseTarget = 'lab' | 'rokuBeta' | 'rokuStore' | 'web'

export type ReleaseFeature =
  | 'syntheticPlayback'
  | 'commercialPlayback'
  | 'externalPlayer'
  | 'rokuPay'
  | 'externalCheckout'
  | 'offDevicePairing'
  | 'ads'
  | 'adultCatalog'
  | 'whiteLabel'
  | 'tmdb'
  | 'commercialCdn'

export type ReleaseEvidence =
  | 'catalogRights'
  | 'rokuBetaApproved'
  | 'rokuStoreCertified'
  | 'rokuPayApproved'
  | 'externalPlayerApproved'
  | 'pairingApproved'
  | 'adsApproved'
  | 'adultCatalogApproved'
  | 'brandRights'
  | 'tmdbLicense'
  | 'tmdbAttributionVerified'
  | 'cdnContractApproved'
  | 'cdnPrivatePlaybackVerified'

type TargetRequirements = Readonly<Partial<Record<ReleaseFeature, readonly ReleaseEvidence[]>>>

const requirements: Readonly<Record<ReleaseTarget, TargetRequirements>> = {
  lab: {
    syntheticPlayback: [],
  },
  rokuBeta: {
    syntheticPlayback: ['rokuBetaApproved'],
  },
  rokuStore: {
    commercialPlayback: ['rokuStoreCertified', 'catalogRights'],
    externalPlayer: ['rokuStoreCertified', 'externalPlayerApproved'],
    rokuPay: ['rokuStoreCertified', 'rokuPayApproved'],
    ads: ['rokuStoreCertified', 'adsApproved'],
    whiteLabel: ['rokuStoreCertified', 'brandRights'],
    tmdb: ['rokuStoreCertified', 'tmdbLicense', 'tmdbAttributionVerified'],
    commercialCdn: [
      'rokuStoreCertified',
      'catalogRights',
      'cdnContractApproved',
      'cdnPrivatePlaybackVerified',
    ],
  },
  web: {
    commercialPlayback: ['catalogRights'],
    externalPlayer: ['externalPlayerApproved'],
    offDevicePairing: ['pairingApproved'],
    ads: ['adsApproved'],
    adultCatalog: ['catalogRights', 'adultCatalogApproved'],
    whiteLabel: ['brandRights'],
    tmdb: ['tmdbLicense', 'tmdbAttributionVerified'],
    commercialCdn: ['catalogRights', 'cdnContractApproved', 'cdnPrivatePlaybackVerified'],
  },
}

export function isReleaseFeatureEnabled(
  target: ReleaseTarget,
  feature: ReleaseFeature,
  requested: boolean,
  verifiedEvidence: ReadonlySet<ReleaseEvidence>,
): boolean {
  if (requested !== true || !Object.hasOwn(requirements, target)) {
    return false
  }

  const targetRequirements = requirements[target]
  if (!Object.hasOwn(targetRequirements, feature)) {
    return false
  }

  return targetRequirements[feature]?.every((requirement) => verifiedEvidence.has(requirement)) ?? false
}

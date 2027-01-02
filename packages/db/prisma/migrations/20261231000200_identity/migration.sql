ALTER TABLE "User" ADD COLUMN "passwordResetRequired" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "RefreshSession"
    ADD COLUMN "consumedAt" TIMESTAMPTZ(3),
    ADD COLUMN "mfaVerified" BOOLEAN NOT NULL DEFAULT false;

CREATE TYPE "IdentityChallengeKind" AS ENUM ('MFA', 'RESET');
CREATE TABLE "IdentityChallenge" (
    "tokenHash" VARCHAR(64) NOT NULL PRIMARY KEY,
    "userId" UUID NOT NULL REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    "kind" "IdentityChallengeKind" NOT NULL,
    "expiresAt" TIMESTAMPTZ(3) NOT NULL,
    "usedAt" TIMESTAMPTZ(3)
);
CREATE INDEX "IdentityChallenge_userId_kind_idx" ON "IdentityChallenge"("userId", "kind");
CREATE INDEX "IdentityChallenge_expiresAt_idx" ON "IdentityChallenge"("expiresAt");

CREATE TABLE "MfaFactor" (
    "userId" UUID NOT NULL PRIMARY KEY REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    "secretEncrypted" TEXT NOT NULL,
    "lastStep" INTEGER
);
CREATE TABLE "MfaRecoveryCode" (
    "userId" UUID NOT NULL REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE,
    "codeHash" VARCHAR(64) NOT NULL,
    "usedAt" TIMESTAMPTZ(3),
    PRIMARY KEY ("userId", "codeHash")
);
CREATE TABLE "IdentityThrottle" (
    "key" VARCHAR(64) NOT NULL PRIMARY KEY,
    "hits" INTEGER NOT NULL,
    "expiresAt" TIMESTAMPTZ(3) NOT NULL
);
CREATE INDEX "IdentityThrottle_expiresAt_idx" ON "IdentityThrottle"("expiresAt");

-- Staging uses a dedicated, non-owner API role. Provisioning still needs the owner.
DO $$
BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname = 'cmtv_app') THEN
        GRANT UPDATE ("passwordHash", "passwordResetRequired", "updatedAt") ON "User" TO cmtv_app;
        GRANT INSERT, UPDATE ON "RefreshSession", "IdentityChallenge" TO cmtv_app;
        GRANT UPDATE ("lastStep") ON "MfaFactor" TO cmtv_app;
        GRANT UPDATE ("usedAt") ON "MfaRecoveryCode" TO cmtv_app;
        GRANT INSERT, UPDATE, DELETE ON "IdentityThrottle" TO cmtv_app;
        GRANT INSERT ON "AuditEvent" TO cmtv_app;
    END IF;
END $$;

BEGIN;

-- Interpret timestamps from the baseline as UTC regardless of the client session.
SET LOCAL TIME ZONE 'UTC';

-- DropForeignKey
ALTER TABLE "MediaAsset" DROP CONSTRAINT "MediaAsset_titleId_fkey";

-- DropForeignKey
ALTER TABLE "MediaAsset" DROP CONSTRAINT "MediaAsset_episodeId_fkey";

-- DropForeignKey
ALTER TABLE "PlaybackSession" DROP CONSTRAINT "PlaybackSession_assetId_fkey";

-- DropForeignKey
ALTER TABLE "PlaybackSession" DROP CONSTRAINT "PlaybackSession_channelId_fkey";

-- AlterTable
ALTER TABLE "Tenant" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "updatedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "User" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "updatedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "RefreshSession" ALTER COLUMN "expiresAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "revokedAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "Account" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "updatedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "Device" ALTER COLUMN "revokedAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "lastSeenAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "PlanVersion" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "Subscription" ALTER COLUMN "startsAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "endsAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "cancelledAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "CatalogTitle" ALTER COLUMN "publishedAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "updatedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "Channel" ALTER COLUMN "publishedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "EpgProgram" ALTER COLUMN "startsAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "endsAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "Provider" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "RightsGrant" ALTER COLUMN "startsAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "endsAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "approvedAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "revokedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "MediaAsset" ADD COLUMN     "titleKind" "MediaKind",
ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "ObjectReplica" ALTER COLUMN "verifiedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "PlaybackSession" ALTER COLUMN "expiresAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "endedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "PlaybackProgress" ALTER COLUMN "updatedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "ConfigVersion" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "AuditEvent" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "OutboxEvent" ALTER COLUMN "createdAt" SET DATA TYPE TIMESTAMPTZ(3),
ALTER COLUMN "publishedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- AlterTable
ALTER TABLE "ConsumerReceipt" ALTER COLUMN "receivedAt" SET DATA TYPE TIMESTAMPTZ(3);

-- CreateIndex
CREATE UNIQUE INDEX "CatalogTitle_id_kind_key" ON "CatalogTitle"("id", "kind");

-- Existing title-level assets must reference a movie. The foreign key rejects invalid legacy rows.
UPDATE "MediaAsset" SET "titleKind" = 'MOVIE' WHERE "titleId" IS NOT NULL;

-- AddForeignKey
ALTER TABLE "MediaAsset" ADD CONSTRAINT "MediaAsset_titleId_titleKind_fkey" FOREIGN KEY ("titleId", "titleKind") REFERENCES "CatalogTitle"("id", "kind") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "MediaAsset" ADD CONSTRAINT "MediaAsset_episodeId_fkey" FOREIGN KEY ("episodeId") REFERENCES "Episode"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PlaybackSession" ADD CONSTRAINT "PlaybackSession_assetId_fkey" FOREIGN KEY ("assetId") REFERENCES "MediaAsset"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PlaybackSession" ADD CONSTRAINT "PlaybackSession_channelId_fkey" FOREIGN KEY ("channelId") REFERENCES "Channel"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "MediaAsset"
  ADD CONSTRAINT "MediaAsset_subject_check" CHECK (
    num_nonnulls("titleId", "episodeId") = 1
    AND ("titleId" IS NOT NULL) = ("titleKind" IS NOT NULL)
    AND ("titleKind" IS NULL OR "titleKind" = 'MOVIE')
  ),
  ADD CONSTRAINT "MediaAsset_duration_check" CHECK ("durationMs" >= 0);

CREATE UNIQUE INDEX "MediaAsset_active_movie_key" ON "MediaAsset" ("titleId")
  WHERE "activeMaster" AND "titleId" IS NOT NULL;
CREATE UNIQUE INDEX "MediaAsset_active_episode_key" ON "MediaAsset" ("episodeId")
  WHERE "activeMaster" AND "episodeId" IS NOT NULL;

ALTER TABLE "PlaybackSession"
  ADD CONSTRAINT "PlaybackSession_subject_check" CHECK (num_nonnulls("assetId", "channelId") = 1);

-- A discovered source may still be unmatched.
ALTER TABLE "SourceItem"
  ADD CONSTRAINT "SourceItem_subject_check" CHECK (num_nonnulls("titleId", "episodeId", "channelId") <= 1);

ALTER TABLE "PlanVersion"
  ADD CONSTRAINT "PlanVersion_bounds_check" CHECK (
    "version" > 0 AND "durationDays" > 0 AND "graceDays" >= 0
    AND "maxDevices" >= 0 AND "maxStreams" >= 0 AND "maxProfiles" >= 0 AND "maxHeight" > 0
    AND "priceMinor" >= 0 AND "creditCost" >= 0 AND "dvrQuotaBytes" >= 0
  );

ALTER TABLE "Subscription"
  ADD CONSTRAINT "Subscription_dates_check" CHECK ("endsAt" > "startsAt");

ALTER TABLE "EpgProgram"
  ADD CONSTRAINT "EpgProgram_dates_check" CHECK ("endsAt" > "startsAt");

ALTER TABLE "RightsGrant"
  ADD CONSTRAINT "RightsGrant_dates_check" CHECK ("endsAt" > "startsAt");

ALTER TABLE "StorageBackend"
  ADD CONSTRAINT "StorageBackend_capacity_check" CHECK ("capacityBytes" >= 0);

ALTER TABLE "MediaObject"
  ADD CONSTRAINT "MediaObject_bytes_check" CHECK ("bytes" >= 0);

ALTER TABLE "PlaybackProgress"
  ADD CONSTRAINT "PlaybackProgress_position_check" CHECK ("positionMs" >= 0);

COMMIT;

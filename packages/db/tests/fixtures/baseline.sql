INSERT INTO "Tenant" ("id", "name", "slug", "createdAt", "updatedAt")
VALUES ('00000000-0000-4000-8000-000000000100', 'Demostración previa', 'snapshot-demo',
        '2026-11-15 12:34:56.789', '2026-11-15 12:34:56.789');

INSERT INTO "Plan" ("id", "tenantId", "name")
VALUES ('00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000100',
        'Plan anterior');

INSERT INTO "PlanVersion" (
    "id", "tenantId", "planId", "version", "mode", "durationDays", "maxDevices", "maxStreams",
    "maxProfiles", "maxHeight", "priceMinor", "currency", "creditCost"
)
VALUES ('00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000100',
        '00000000-0000-4000-8000-000000000101', 1, 'STREAMING', 30, 2, 1, 2, 720,
        9007199254740993, 'MXN', 3);

INSERT INTO "CatalogTitle" ("id", "kind", "name", "updatedAt")
VALUES ('00000000-0000-4000-8000-000000000103', 'MOVIE', 'Película del snapshot',
        '2026-11-15 12:34:56.789');

INSERT INTO "MediaAsset" ("id", "titleId", "version", "state", "activeMaster")
VALUES ('00000000-0000-4000-8000-000000000104', '00000000-0000-4000-8000-000000000103',
        1, 'READY', true);

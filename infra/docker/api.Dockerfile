FROM node:24.24.0-bookworm-slim AS prisma-runtime
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssl \
    && rm -rf /var/lib/apt/lists/*

FROM prisma-runtime AS build
WORKDIR /workspace
RUN npm install --global --no-audit --no-fund pnpm@12.30.1
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml turbo.json tsconfig.base.json .nvmrc eslint.config.mjs ./
COPY apps/api apps/api
COPY packages/contracts packages/contracts
COPY packages/db packages/db
COPY packages/db-migrate/package.json packages/db-migrate/package.json
COPY packages/sdk packages/sdk
RUN pnpm install --filter @cmtv/api... --filter @cmtv/db-migrate --frozen-lockfile \
    && pnpm exec turbo run build --filter=@cmtv/api \
    && pnpm --filter @cmtv/api deploy --legacy --prod /runtime \
    && pnpm --filter @cmtv/db-migrate deploy --legacy --prod /migration

FROM node:24.24.0-bookworm-slim AS api
WORKDIR /app
COPY --from=build --chown=node:node /runtime ./
COPY --chown=node:node infra/docker/staging-env.mjs /opt/cmtv/staging-env.mjs
ENV NODE_ENV=production API_HOST=0.0.0.0 API_PORT=3000 CMTV_WITH_REDIS=1
USER node
EXPOSE 3000
CMD ["node", "--import=/opt/cmtv/staging-env.mjs", "dist/server.js"]

FROM prisma-runtime AS migrate
WORKDIR /migration
COPY --from=build --chown=node:node /migration ./
COPY --chown=node:node packages/db/prisma.config.ts ./
COPY --chown=node:node packages/db/prisma ./prisma
COPY --chown=node:node infra/docker/staging-env.mjs /opt/cmtv/staging-env.mjs
USER node
CMD ["node", "--import=/opt/cmtv/staging-env.mjs", "node_modules/prisma/build/index.js", "migrate", "deploy"]

FROM postgres:18.7-trixie AS postgres
COPY infra/docker/init-staging-postgres.sh /docker-entrypoint-initdb.d/10-cmtv-app.sh

FROM node:24.24.0-bookworm-slim AS init-secrets
COPY infra/docker/init-staging-secrets.mjs /opt/cmtv/init-staging-secrets.mjs
CMD ["node", "/opt/cmtv/init-staging-secrets.mjs"]

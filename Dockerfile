# syntax=docker/dockerfile:1
FROM node:26-alpine AS base
# Corepack is no longer distributed with Node 26, so install pnpm directly.
RUN npm install -g pnpm@12.31.0 && npm cache clean --force

# ---- deps ----
FROM base AS deps
WORKDIR /app
COPY package.json pnpm-workspace.yaml pnpm-lock.yaml ./
COPY prisma.config.ts ./
COPY prisma ./prisma
# Install npm deps and generate the Prisma client (postinstall script) so the
# generated `prisma/generated` tree is present for both build and runtime.
# pnpm-workspace.yaml carries the `allowBuilds` list (native deps whose
# install scripts may run), replacing the old deno.json `allowScripts`.
RUN pnpm install --frozen-lockfile

# ---- build ----
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# Build the Vite/Nitro bundle (.output/) with the node-server preset.
RUN pnpm build

# ---- runtime ----
FROM base AS runner
WORKDIR /app
ENV NODE_ENV=production
USER node

# The Nitro node-server preset externalizes node deps (e.g. @prisma/client)
# and the startup command runs `prisma migrate deploy`, so ship the full
# node_modules tree (incl. the generated Prisma client) alongside .output.
# Static assets live inside .output/public (the build inlines public/).
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/.output ./.output
COPY --from=builder --chown=node:node /app/prisma ./prisma
COPY --from=builder --chown=node:node /app/prisma.config.ts ./prisma.config.ts
COPY --from=builder --chown=node:node /app/package.json ./package.json

EXPOSE 3000
ENV PORT=3000
ENV HOST=0.0.0.0

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:${PORT:-3000}/ || exit 1

# Apply migrations then start the Nitro server (node-server preset).
# The prisma CLI is invoked via its local bin: `pnpm exec` would try to
# re-resolve dependencies and write the lockfile, which fails at runtime.
CMD ["sh", "-c", "./node_modules/.bin/prisma migrate deploy && node .output/server/index.mjs"]

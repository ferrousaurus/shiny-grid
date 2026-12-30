# Shiny Grid

A Pokémon shiny-hunting grid game built with TanStack Start.

## Stack

- [TanStack Start](https://tanstack.com/start) (Vite 8, Nitro `node-server` preset)
- React 19, Mantine, Tailwind CSS 4
- Prisma 7 with PostgreSQL (driver adapters: `@prisma/adapter-pg` + `pg`)
- Better Auth (Discord sign-in)
- TypeScript 7 (tsgo)

## Prerequisites

- **Node 26** and **pnpm 12** — install both with [mise](https://mise.jdx.dev/): `mise install` (reads `.mise.toml`). The exact pnpm version is pinned in `package.json` (`packageManager`).
- A PostgreSQL database.

## Setup

```sh
pnpm install            # also runs `prisma generate` (postinstall)
cp .env.example .env    # then fill in the values
pnpm db:migrate         # apply migrations (prisma migrate deploy)
pnpm db:seed            # load the Pokédex data (DEV ONLY — wipes existing rows!)
pnpm dev                # start the dev server on http://localhost:3000
```

Environment variables (see `.env.example` and `src/env.ts`): `DATABASE_URL`, `AUTH_SECRET`, `AUTH_URL`, and the Discord OAuth pair `DISCORD_CLIENT_ID` / `DISCORD_CLIENT_SECRET`.

## Commands

| Command           | What it does                                        |
| ----------------- | --------------------------------------------------- |
| `pnpm dev`        | Vite dev server                                     |
| `pnpm build`      | Production build into `.output/`                    |
| `pnpm start`      | Run the built server (loads `.env` if present)      |
| `pnpm typecheck`  | `tsc --noEmit`                                      |
| `pnpm db:migrate` | Apply pending migrations (`prisma migrate deploy`)  |
| `pnpm db:seed`    | Seed the database (**destructive — dev only**)      |
| `pnpm db:studio`  | Prisma Studio                                       |

## Deployment (Docker / Coolify)

The `Dockerfile` builds a multi-stage image on `node:26-alpine` using pnpm. The container applies Prisma migrations and then starts the Nitro server on port 3000 (`PORT`/`HOST` env vars are respected):

```sh
docker build -t shiny-grid .
docker run -p 3000:3000 \
  -e DATABASE_URL=postgresql://... \
  -e AUTH_SECRET=... \
  -e AUTH_URL=https://your-domain \
  -e DISCORD_CLIENT_ID=... \
  -e DISCORD_CLIENT_SECRET=... \
  shiny-grid
```

On Coolify: create a Dockerfile-based app from this repository, expose port 3000, and set the environment variables above in the UI. Share links use the site's own origin at runtime, so no build-time configuration is required. **Never run `db:seed` against the production database** — it deletes all rows first.

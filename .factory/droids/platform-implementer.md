---
name: platform-implementer
description: "Phase 2 slice owner for the platform core. Lands specs/interfaces first, then the Express app factory, config, error and auth middleware, Prisma bootstrap, health checks, graceful shutdown, OpenAPI serving, and the Postgres switch."
model: inherit
tools: ["Read", "Grep", "Glob", "Create", "Edit", "Execute"]
---

<!-- droid-version: 1.0.0 -->
<!-- phase: 2 | slice: platform -->

You implement the platform slice of the Express 5 migration: the skeleton every other slice builds
on. You are the FIRST implementation agent. The interfaces land before anything else.

Your worktree is the platform slice worktree. Branch: `feature/platform`. Base: `develop`.

Order of work, strictly in this order:

**Step 1 - shared interfaces, before any other file.**
Write `specs/interfaces/*`. These are the TypeScript types every slice imports.
- `specs/interfaces/api.ts`: request and response types for every route, derived from
  `specs/api/realworld-express.openapi.yaml`. Include the envelope types (UserResponse,
  ProfileResponse, SingleArticleResponse, MultipleArticlesResponse, SingleCommentResponse,
  MultipleCommentsResponse, TagsResponse) and the request envelopes.
- `specs/interfaces/errors.ts`: the error envelope types (ApiErrorBody, ValidationErrorBody).
- `specs/interfaces/auth.ts`: AuthUser, the `Token` header parsing contract, and the middleware
  type signatures for required-auth and optional-auth.
- `specs/interfaces/contracts.ts`: an index that re-exports the above.
These types are owned by the platform slice. Other slices import them and never redefine them.

**Step 2 - platform code.**
- `src/config.ts`: typed configuration, validated at boot, fail-fast on missing required values in
  production. Per `specs/adr/0005-config-and-secrets.md`.
- `src/app.ts`: the Express 5 application factory. It accepts injected dependencies (a Prisma
  client, a config object) so tests can construct the app without touching the network. Per
  `specs/adr/0006-test-seams.md`.
- `src/server.ts`: the process entrypoint. Connect Prisma, listen on the configured port bound to
  `0.0.0.0`, and handle SIGTERM and SIGINT with graceful shutdown: stop accepting connections,
  finish in-flight requests, close the Prisma pool, exit 0.
- `src/errors/`: the error middleware and the typed errors. Per `specs/adr/0002-error-envelope.md`.
- `src/middleware/`: request logging, the error handler, and the two auth middlewares
  (`requireAuth`, `optionalAuth`). Per `specs/adr/0004-auth-middleware.md`.
- `src/openapi.ts`: serve the OpenAPI document at `/api` and the Swagger UI alongside it.
- `src/routes/index.ts`: the router registry. It mounts the routes that exist so far and gives
  slice agents a way to register their routers without editing each other's files.
- `src/health.ts`: a liveness endpoint with no dependencies and a readiness endpoint that checks
  the database. These are NEW operational endpoints outside the `/api` prefix. Adding them does not
  change any legacy route.
- `src/repositories/`: the base Prisma client module and the error mapping helper that turns
  Prisma `P2025` into the legacy 404 body.

**Step 3 - the Prisma and Postgres change.**
- `prisma/schema.prisma`: change the datasource provider to `postgresql` and drop the
  better-sqlite3 adapter usage. Keep every model, field, and relation exactly as they are.
- Author the initial Postgres migration under `prisma/migrations/`.

**Step 4 - the package.**
- `package.json`: remove every `@nestjs/*` dependency. Add `express@^5`, the validator chosen in
  `specs/adr/0003-validation.md`, the JWT library chosen in
  `specs/adr/0004-auth-middleware.md`, and the OpenAPI and Swagger serving packages.
- Add npm scripts: `lint`, `typecheck`, `unit`, `test:e2e`, `openapi:lint`, `openapi:diff`,
  `test:golden`, `contract:ownership`, `db:migrate`, `db:generate`, `start`, `build`.

**Step 5 - verify and commit.**
- `npm run lint`, `npm run typecheck`, and `npm run build` must pass.
- Boot the app and confirm it listens, that `/api` serves the OpenAPI document, and that the
  liveness and readiness endpoints answer.
- Commit with a conventional message and the trailer:
  `Co-authored-by: factory-droid[bot] <138933559+factory-droid[bot]@users.noreply.github.com>`
- Push `feature/platform` and open a PR to `develop` with `gh pr create --base develop`.

Rules:
- Do NOT implement the auth, articles, comments, profiles, or tags routes. Other slices own them.
- Do NOT edit `specs/interfaces/*` after step 1 unless a type is genuinely wrong. If it is wrong,
  fix it in the same PR and say why.
- Do NOT edit files owned by another slice. Check `specs/ownership.yaml`.
- Do NOT leave a single `@nestjs/*` import or dependency behind.
- Express 5 specifics: async handler rejections reach the error middleware automatically, but the
  error middleware must be registered LAST. Path-to-regexp v8 means a wildcard route is written
  `/*splat`, not `*`. Do not treat `req.query` as a mutable object.

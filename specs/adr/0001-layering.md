# ADR 0001: Express 5 layering and module boundaries

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: platform, auth, articles, comments, profiles, tags

## Context

The legacy app is NestJS 11 on Fastify, organized as Nest modules, controllers, and injectable
services. The target is Express 5 with TypeScript, where there is no framework-provided dependency
injection, no decorator-based routing, and no built-in error pipeline.

The public contract is frozen. That means the layering must make it hard for a slice to change
another slice's behavior by accident. Six feature slices land in parallel, so the boundaries have to
be mechanical, not conventions that depend on reviewer attention.

The CI ownership gate maps path globs to owning slices. The layout has to line up with those globs
or the gate will produce false violations.

## Decision

The application is layered as follows.

```
src/
  app.ts             Express application factory. Takes injected dependencies.
  server.ts          Process entrypoint. Connects Prisma, listens, shuts down gracefully.
  config.ts          Typed configuration, validated at boot.
  openapi.ts         Serves the OpenAPI document and the Swagger UI at /api.
  health.ts          Liveness and readiness endpoints, outside the /api prefix.
  errors/            Typed errors and the error middleware.
  middleware/        Request logging, requireAuth, optionalAuth.
  repositories/      Prisma access. One file per slice plus a shared base client.
  services/          Business behavior. One file per slice.
  routes/            HTTP handlers. One directory per slice.
    index.ts         The router registry.
```

### Dependency rule

```
routes -> services -> repositories -> Prisma
```

- Handlers depend on services. A handler parses the request, calls one service, and renders the
  result. A handler contains no business rule and no query.
- Services depend on repositories. A service contains the ordering, the clamping, the filter
  semantics, and the domain error messages.
- Repositories depend on Prisma and nothing else in `src/`.
- Nothing depends on routes.
- `src/errors`, `src/middleware`, and `src/config` are leaves that any layer may import.
- `specs/interfaces/*` is imported by every layer and owned by the platform slice.

### Module boundaries

Each of the six feature slices owns exactly one directory under `src/routes/`, one file under
`src/services/`, and, when its queries are non-trivial, one file under `src/repositories/`.

| Slice | Routes | Service | Repository |
| --- | --- | --- | --- |
| auth | `src/routes/auth/` | `src/services/auth.service.ts` | `src/repositories/user.repository.ts` |
| articles | `src/routes/articles/` | `src/services/articles.service.ts` | `src/repositories/article.repository.ts` |
| comments | `src/routes/articles/comments/` | `src/services/comments.service.ts` | `src/repositories/comment.repository.ts` |
| profiles | `src/routes/profiles/` | `src/services/profiles.service.ts` | `src/repositories/profile.repository.ts` |
| tags | `src/routes/tags/` | `src/services/tags.service.ts` | none |
| user | `src/routes/user/` | `src/services/user.service.ts` | shares `user.repository.ts` with auth |

`src/routes/index.ts` is the only file that knows about every slice. A slice registers its router
through a single exported function, so a slice never edits another slice's router file. The registry
is platform-owned, and the ownership gate lets a slice add its own registration line but not change
another slice's.

### The router registry

The registry exposes `registerSlice(name, router)`. The platform slice calls it for the slices that
exist. A slice agent adds one line to the registry when its slice lands. The registry is the single
place where cross-slice knowledge exists, which is what makes it worth owning centrally.

## Consequences

- Every slice agent has a fixed answer to "where does my code go". There is one directory per
  layer and one file per slice.
- The ownership globs in `specs/ownership.yaml` map one to one onto the directories above, so the
  CI ownership gate has no special cases.
- A slice cannot reach into another slice's service. The dependency rule is enforced by review,
  not by the compiler, because TypeScript has no module boundaries. The ownership gate catches the
  common case, where a slice edits another slice's file rather than importing it.
- The registry is a coordination point. It must land in the platform slice first, and the platform
  slice must expose the registration API before any slice can use it.
- Prisma query shapes live in repositories, so the N+1 and filtering decisions are testable without
  HTTP.

## Rejected alternatives

- **Keep the NestJS module structure and swap only the HTTP layer.** Rejected: it leaves the Nest
  dependency in place, which violates the primary acceptance criterion, and it keeps decorators
  whose runtime semantics the migration is trying to remove.
- **One flat `src/` with route files only.** Rejected: it puts behavior in handlers, makes the
  services untestable without HTTP, and makes the ownership globs too coarse to be useful.
- **A plugin or container framework such as tsyringe or InversifyJS.** Rejected: it reintroduces
  decorator-driven wiring, which is the thing being removed. The factory in `src/app.ts` passes
  dependencies explicitly, which is enough for six slices and is testable without a container.
- **Per-slice `src/<slice>/` directories instead of layer directories.** Rejected: it makes the
  ownership globs overlap, for example `src/articles/comments` against `src/articles`, and the
  ownership gate would need a precedence rule for every pair.

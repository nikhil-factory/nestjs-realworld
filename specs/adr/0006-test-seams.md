# ADR 0006: Test seams and the Postgres isolation strategy

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: platform, regression

## Context

The legacy app has zero tests. Jest is configured but there is no `.spec.ts` file. The migration
needs a regression suite that covers all 19 routes, runs in GitHub Actions on every pull request,
and burns no agent tokens.

Two problems make the legacy structure awkward to test:

- `main.ts` calls `bootstrap()` at module scope. Importing the app starts the HTTP server.
- `PrismaService` builds its own better-sqlite3 adapter from `process.env.DATABASE_URL` inside the
  constructor. A test cannot inject a client.

The target also moves from SQLite to Postgres. A Postgres test database shared between workers
produces order-dependent failures, and a shared schema means one worker's rollback destroys another
worker's data.

## Decision

### The app factory takes its dependencies

`src/app.ts` exports `createApp(deps)`:

```ts
export interface AppDependencies {
  prisma: PrismaClient;
  config: Config;
}

export function createApp(deps: AppDependencies): Express;
```

The factory does not read the environment, does not connect to anything, and does not listen. It
builds the Express instance and returns it. `src/server.ts` is the only file that reads the
environment, connects Prisma, and listens.

A test constructs the app with its own Prisma client and its own config, mounts it on an ephemeral
port, or drives it with the Playwright `request` fixture against a real server.

### Prisma is injected, never imported

Repositories receive the Prisma client through the factory, not through a module-level singleton.
There is no global Prisma client. This is what makes a test able to point the app at a different
schema.

### One Postgres schema per worker

Each Playwright worker gets its own schema:

```
schema_e2e_<workerIndex>
```

- The schema is created before the worker's tests run and dropped after.
- The datasource URL for that worker is
  `postgresql://user:pass@host:5432/db?schema=schema_e2e_<workerIndex>`.
- Workers never share a schema. A worker that creates a user cannot affect another worker's
  assertions.
- The schema name is derived from the worker index, which Playwright assigns and keeps stable.

### Deterministic seeds

The seed uses fixed timestamps. A row created at `2026-01-01T00:00:00.000Z` always serializes the
same way, so the golden snapshots are stable. The seed never calls `Date.now()`.

### JWTs are minted in the test process

The suite signs its own tokens with the same secret and the same payload shape as production. The
suite does not call the register and login endpoints to obtain a token, because a broken
implementation of those endpoints would then hide behind a green suite. The auth endpoints have
their own dedicated tests.

### The clock is injected

Services that stamp `createdAt` or `updatedAt` take a clock function from the dependency bundle.
The default is `Date.now`. A test can inject a fixed clock.

### The suite is an API suite

Playwright's `request` fixture, not a browser. There is exactly one browser spec, which asserts
that the Swagger UI at `/api` renders. A browser for the other 19 routes would be slower and would
test nothing that the contract covers.

## Consequences

- Tests construct the app without booting a server or reading the environment.
- A worker cannot corrupt another worker's data, so the suite can run in parallel without
  coordination.
- Golden snapshots are stable, because timestamps and ids are controlled.
- The auth endpoints cannot mask a regression elsewhere, because the suite does not depend on them.
- `src/app.ts` and `src/server.ts` are separate files. That split is what makes the seam possible.
- The injected clock and the injected Prisma client are extra parameters on every service. That is
  the cost, and it is small.

## Rejected alternatives

- **Test against a running server started by the test harness, with the app reading the
  environment.** Rejected: it couples the test to the process environment, makes a missing
  variable a test failure instead of a boot failure, and prevents injecting a schema.
- **One shared database with transaction rollback per test.** Rejected: it does not work with
  parallel workers, and a transaction cannot contain the HTTP boundary.
- **Mock the repository layer.** Rejected: the regression suite exists to prove that the database
  queries, the ordering, and the filters behave the same. Mocking them proves nothing about the
  thing that changed.
- **Snapshot the whole response body without normalizing.** Rejected: ids, dates, and tokens differ
  on every run, so the suite would be permanently red.

# ADR 0005: Configuration and secrets

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: platform, aws

## Context

The legacy app reads two environment variables: `DATABASE_URL` and `JWT_SECRET`. `JWT_SECRET` has
a fallback of `defaultSecret` inside the JWT strategy, which means a deployment that forgets to
set it silently authenticates with a publicly known key. `DATABASE_URL` has a fallback of
`file:./dev.db`, which in a container means a database that disappears with the container.

The target runs on ECS Fargate behind an ALB with RDS Postgres. Every credential has to come from
Secrets Manager, injected as an ECS task definition environment variable.

## Decision

### The configuration object

`src/config.ts` exports a typed, frozen configuration object built by a single `loadConfig()`
function. It is parsed once at boot and validated there. Nothing reads `process.env` outside this
file.

### The environment variables

| Variable | Type | Required | Default | Source in production |
| --- | --- | --- | --- | --- |
| `NODE_ENV` | string | no | `development` | task definition |
| `PORT` | integer | no | `3000` | task definition |
| `HOST` | string | no | `0.0.0.0` | task definition |
| `DATABASE_URL` | string | yes in production | none | Secrets Manager |
| `JWT_SECRET` | string | yes in production | none | Secrets Manager |
| `JWT_EXPIRES_IN` | string | no | `86400` (seconds) | task definition |
| `CORS_ORIGIN` | string | no | `*` | task definition |
| `LOG_LEVEL` | string | no | `info` | task definition |
| `SWAGGER_ENABLED` | boolean | no | `true` | task definition |

### Fail-fast

In production, a missing `DATABASE_URL` or `JWT_SECRET` is a boot failure with a clear message
naming the variable. The app does not start, and it does not start with a default.

In development, a missing `DATABASE_URL` is still a boot failure, because a default file path
silently creates a throwaway database that hides a misconfiguration. A missing `JWT_SECRET` in
development gets a generated random value that is logged once at startup, so a developer does not
have to configure anything to run locally, and two restarts invalidate the previous token.

There is no `defaultSecret` fallback anywhere. That value was in the legacy code and it is removed.

### Secrets

- No secret is committed. `.env` is ignored, and the repository's `.env.example` contains
  placeholders only.
- In ECS, `DATABASE_URL` and `JWT_SECRET` are task definition `secrets` entries, backed by Secrets
  Manager. They are not plain `environment` entries.
- No secret is passed on a command line and no secret is echoed into a log.
- The deploy script prints the account and region, never a credential value.

### The database URL

The RDS connection string is assembled from Secrets Manager. It carries `sslmode=require` in
production, because RDS requires TLS and the Prisma Postgres engine negotiates it.

## Consequences

- A misconfigured production deployment fails immediately and visibly instead of running with a
  known JWT key.
- The configuration surface is one file, so a slice agent never reads `process.env` directly.
- The legacy `defaultSecret` fallback is gone. That is a deliberate security improvement, and it
  cannot break a client, because no client depends on the app signing with a default.
- Local development needs no configuration beyond `DATABASE_URL`.
- The environment variable table in the README is generated from this list, so it cannot drift.

## Rejected alternatives

- **Keep reading `process.env` at the point of use.** Rejected: it spreads configuration across the
  codebase, makes the fail-fast behavior impossible, and makes the README table impossible to keep
  accurate.
- **Use a configuration file committed to the repository.** Rejected: it makes secrets a
  repository concern.
- **Use `@nestjs/config`, which is what the legacy app used.** Rejected: it is a Nest dependency,
  and the acceptance criterion is zero `@nestjs/*` packages.
- **Validate the configuration lazily, on first use.** Rejected: a missing variable would then
  surface as a runtime error on one route instead of a boot failure for the whole service.

# AGENTS.md

Durable instructions for every agent working in this repository. Read this file before touching code.

## Mission

Migrate the Conduit (RealWorld) API from **NestJS 11 on Fastify** to **Express 5 + TypeScript**,
preserving the public JSON contract byte-for-byte, and move the datastore from SQLite to
PostgreSQL on RDS behind an ALB and ECS Fargate.

The migration is executed by a fleet of agents. Each agent owns a slice. See `PLAN.md` for the
full program and `specs/INDEX.md` for the contract set.

## Hard rules

1. **Zero `@nestjs/*` dependencies** in the final `package.json`. `npm ls @nestjs/*` must
   resolve nothing. Do not leave a Nest package "just for types".
2. **The public contract does not change.** 19 routes, same paths, same methods, same status codes,
   same JSON keys in the same order, same `null` vs `""` handling, same error bodies. Read
   `specs/legacy/legacy-api-contract.json` before writing any handler.
3. **Auth scheme stays `Token <jwt>`**, not `Bearer`. The OpenAPI document declares it and the
   diff gate checks it.
4. **Global prefix `/api`** and **Swagger UI at `/api`** are retained.
5. **Own your paths only.** `specs/ownership.yaml` maps path globs to the owning slice. A PR that
   touches another slice's paths fails CI with the owner's name. If you genuinely need another
   slice's path, ask; do not edit it.
6. **Import the shared contracts from `specs/interfaces/*`.** Do not redefine a shared type
   locally, and do not edit `specs/interfaces/*` — the platform slice owns it.
7. **Deterministic work belongs in CI, not in agent prompts.** If a check can be a script or a
   workflow, put it in `.factory/scripts/` or `.github/workflows/`.
8. **No secrets in the repository.** `.env` stays ignored. Runtime secrets come from Secrets
   Manager via the ECS task definition.
9. **Do not rewrite published history.** No force-push to `main` or `develop`. No rewriting
   another contributor's PR (PR #1 belongs to `thrilldavis`).

## Repository layout

```text
src/                 Express application (routes, services, middleware, config)
prisma/              schema.prisma + migrations (provider: postgresql)
specs/               contracts, ADRs, shared interfaces, ownership, proposals, testing
tests/e2e/           Playwright API regression suite
infra/aws/           Dockerfile, ECS task definition, ALB/RDS/CloudFormation
.factory/droids/     the agent fleet
.factory/skills/     per-stage procedures
.factory/commands/   /migrate, /review-pr, /eval, /fleet-status
.factory/scripts/    deterministic steps
.factory/workstreams/ the goal the workstream orchestrator is given
.factory/missions/   the deprecated headless fallback for `droid exec --mission`
.factory/prompts/    the per-slice prompt each fleet agent runs with
.github/workflows/   CI gates
evals/               agent scorecards
```

## Branching and worktrees

```text
main -> release/x.y.z -> develop -> feature/<slice>
```

- Work happens on `feature/<slice>` branches branched from `develop`.
- One worktree per slice: `git worktree add .worktrees/<slice> -b feature/<slice> develop`.
  Run agents with `droid exec --cwd .worktrees/<slice>`.
- Slice agents open PRs with `gh pr create --base develop`. Reviewers comment on the PR.
  The merge coordinator squash-merges.
- `develop` is the integration branch. `main` only receives released code.

## Contract gates

These fail CI. They are not style preferences.

| Gate | Command | Fails when |
| --- | --- | --- |
| Ownership | `.factory/scripts/ownership-check.sh` | A PR touches a path owned by another slice |
| OpenAPI drift | `npm run openapi:diff` | The served document differs from `specs/api/realworld-express.openapi.yaml` |
| Golden JSON | `npm run test:golden` | A response body differs from the recorded snapshot |
| Regression | `npm run test:e2e` | Any of the 19 routes deviates from the legacy contract |
| Types | `npm run typecheck` | `tsc --noEmit` fails |
| Lint | `npm run lint` | ESLint or Prettier fails |

## Local verification

Node 22 is required. On this machine it lives at `/opt/homebrew/opt/node@22/bin`:

```sh
export PATH=/opt/homebrew/opt/node@22/bin:$PATH
node --version    # v22.24.0
npm ci
npm run lint && npm run typecheck
```

**There is no Docker daemon on this machine.** The Docker client is installed, but there is no
`dockerd`, no `/var/run/docker.sock`, and no `docker compose`. Therefore:

- Do not put `docker build` or `docker compose` in the local verification steps. They fail here.
- Container and image work is verified in GitHub Actions, once the owner enables Actions.
- The regression suite needs a reachable Postgres. Until one is available it runs in CI against a
  service container.

The Postgres-backed suite, where a Postgres is reachable:

```sh
export DATABASE_URL="postgresql://conduit:conduit@localhost:5432/conduit"
npm run test:e2e
```

## Conventional commits

```text
feat(auth): add register and login
fix(articles): preserve empty-body delete response
docs(readme): replace stale TypeORM instructions
chore(ci): add openapi drift gate
```

Always end the commit message with:

```text
Co-authored-by: factory-droid[bot] <138933559+factory-droid[bot]@users.noreply.github.com>
```

## Definition of done for any slice PR

- [ ] The slice's routes behave exactly as recorded in `specs/legacy/legacy-api-contract.json`.
- [ ] `npm run lint`, `npm run typecheck`, `npm run test:e2e` pass locally and in CI.
- [ ] The served OpenAPI matches the baseline.
- [ ] No file outside this slice's `specs/ownership.yaml` globs was modified.
- [ ] `README.md` and the env table are updated if the slice changed setup or configuration.
- [ ] The PR description names the slice, the routes it covers, and how it was verified.

## Known environment facts

- **GitHub Actions are disabled on this repository.** The owner must enable them at the repository
  settings level. Until then, CI gates do not run, and local verification is the only signal.
- **PR #1** (by `thrilldavis`) adds a CI workflow and lint fixes. It is another author's work. Do not
  close, rewrite, or force-push it. If the `ci-engineer` workflow supersedes it, the owner decides.
- The app currently listens on port `3000` and binds `0.0.0.0`.
- The Prisma schema uses `provider = "sqlite"` with `@prisma/adapter-better-sqlite3`. The target
  uses `provider = "postgresql"` with the standard Prisma client.

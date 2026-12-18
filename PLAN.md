# NestJS → Express 5 Migration Program

Status: **approved, phase 1 starting**. This file is the contract between the fleet and the humans.
Every droid, skill, and command in `.factory/` exists to execute a section of this plan.

- Repository: `nikhil-factory/nestjs-realworld` (public, default branch `main`)
- Target: Express 5 + TypeScript, zero `@nestjs/*` dependencies, Prisma on PostgreSQL
- Non-goal: changing the RealWorld JSON contract. The 19 public routes keep the same shape, key
  order, status codes, and error envelopes. The only exceptions are the five divergences recorded
  in `specs/api/contract.md` (D-1 to D-5), two of which need an owner decision.

---

## 0. Verified starting state

Measured directly from the clone at commit `2ae16c5` ("initial commit"), not from the README.

| Fact | Value |
| --- | --- |
| Framework | NestJS 11.1.16 on the **Fastify** adapter (`@nestjs/platform-fastify`, `fastify` 5.8.2) |
| Express adapter | **Absent.** `@nestjs/platform-express` is not a dependency. The README is wrong about this. |
| Data layer | Prisma 7.5 with `@prisma/adapter-better-sqlite3`, SQLite (`datasource db { provider = "sqlite" }`) |
| Passwords | `argon2` 0.44 (`hash` on register, `verify` on login) |
| Auth | `passport-jwt`, scheme **`Token`** (`ExtractJwt.fromAuthHeaderWithScheme('Token')`), secret from `JWT_SECRET`, payload `{ username, sub }` |
| Validation | `class-validator` DTOs + global `ValidationPipe({ transform: true })` |
| Docs | `@nestjs/swagger`, `DocumentBuilder`, served at **`/api`**, global prefix **`/api`** |
| Routes | **19** API routes across 6 controllers (`users`, `user`, `articles`, `articles/comments`, `profiles`, `tags`) |
| Tests | **Zero.** Jest is configured (`rootDir: src`, `testRegex: .*\.spec\.ts$`) but no `.spec.ts` file exists |
| CI | **None on `main`.** No `.github/workflows/` |
| Containers | **None.** No Dockerfile, no k8s/Render/Fly manifests, no deploy target |
| Infrastructure | The Render account has **zero projects**. Nothing runs anywhere today |
| Open PR | **#1** by `thrilldavis` — "ci: add fast GitHub Actions workflow (lint, build, boot smoke test)". Notes GitHub Actions are disabled repo-wide. It is another author's work and is **not** touched by this program without the owner's call |
| Toolchain | `gh` 2.102 authenticated; `droid` CLI 1.36.0 present; Node 22.24.0 at `/opt/homebrew/opt/node@22/bin`; **Docker client 29.9.1 is installed, but there is no Docker daemon, no `/var/run/docker.sock`, and no `docker compose`** |

### Route inventory (authoritative, 19)

| # | Method | Path | Auth | Success | Response |
| --- | --- | --- | --- | --- | --- |
| 1 | POST | `/api/users` | none | 200 | `{ user }` |
| 2 | POST | `/api/users/login` | none | 200 | `{ user }` |
| 3 | GET | `/api/user` | required | 200 | `{ user }` |
| 4 | PUT | `/api/user` | required | 200 | `{ user }` |
| 5 | GET | `/api/articles` | optional | 200 | `{ articles, articlesCount }` |
| 6 | GET | `/api/articles/feed` | required | 200 | `{ articles, articlesCount }` |
| 7 | GET | `/api/articles/:slug` | optional | 200 | `{ article }` |
| 8 | POST | `/api/articles` | required | 200 | `{ article }` |
| 9 | PUT | `/api/articles/:slug` | required | 200 | `{ article }` |
| 10 | DELETE | `/api/articles/:slug` | required | 200 | `{}` (empty body — see §0.1) |
| 11 | POST | `/api/articles/:slug/favorite` | required | 200 | `{ article }` |
| 12 | DELETE | `/api/articles/:slug/favorite` | required | 200 | `{ article }` |
| 13 | GET | `/api/articles/:slug/comments` | optional | 200 | `{ comments }` |
| 14 | POST | `/api/articles/:slug/comments` | required | 200 | `{ comment }` |
| 15 | DELETE | `/api/articles/:slug/comments/:commentId` | required | 200 | `{}` (empty body — see §0.1) |
| 16 | GET | `/api/profiles/:username` | optional | 200 | `{ profile }` |
| 17 | POST | `/api/profiles/:username/follow` | required | 200 | `{ profile }` |
| 18 | DELETE | `/api/profiles/:username/follow` | required | 200 | `{ profile }` |
| 19 | GET | `/api/tags` | none | 200 | `{ tags }` |

### 0.1 Quirks that must survive the migration

These are observable behaviors of the current app, captured by booting the legacy service and
exercising it with `curl`. The migration reproduces them exactly. The **authoritative list is
`specs/legacy/legacy-api-contract.json`**: 22 quirks (`Q01` to `Q22`), each with the affected route
ids, the observed behavior, the cause, and a severity. The summary below is the same list in prose.
The regression suite asserts every one of them.

1. **(Q01, Q02)** Both delete routes return `200 {}` — an empty object, **not** `{ article }` or
   `{ comment }`. The Nest services call `prisma.*.delete()` without returning it, so the
   controller wraps `undefined`.
2. **(Q03)** Every create route returns **200**, not 201 (`@HttpCode(200)` on register, login,
   create article, create comment, favorite, follow).
3. **(Q04)** Every delete route returns **200**, not 204.
4. **(Q05)** `User.bio` and `User.image` are `""` when unset. `Profile.bio` and `Profile.image` are
   `null` when unset. The same column produces two different JSON representations.
5. **(Q06)** `Article.tagList` is **sorted alphabetically**, not in creation order.
6. **(Q07)** The article JSON key order is `tagList, title, slug, description, body, author,
   favorited, favoritesCount, createdAt, updatedAt`.
7. **(Q08)** The user JSON key order is `username, email, bio, image, token`.
8. **(Q09)** `limit` defaults to 20 and is clamped to a maximum of 20. `limit=0` returns zero
   articles.
9. **(Q10)** `articlesCount` is the total number of articles matching the filters, not the size of
   the page.
10. **(Q11)** The `author` and `favorited` filters match on a **substring** of the username. The
    `tag` filter is an **exact** match.
11. **(Q12)** Articles and comments are ordered by `id` descending. Tags are ordered by `name`
    ascending.
12. **(Q13)** **Request validation never runs.** The `class-validator` DTOs and the global
    `ValidationPipe` are declared but never applied to the nested request bodies. Registering with
    the email `not-an-email` and the password `x` succeeds with 200.
13. **(Q14)** A request missing its required top-level key returns **500**
    `{"statusCode":500,"message":"Internal server error"}`.
14. **(Q15)** Creating an article without `tagList` returns **500**, because `dto.tagList` is not
    iterable. The key must be present even when it is empty.
15. **(Q16)** A unique constraint violation returns **500**
    `{"statusCode":500,"code":"P2002","error":"Internal Server Error","message":"..."}`.
16. **(Q17)** The 404 body leaks the raw Prisma error, which contains an **absolute filesystem
    path** and a **source-code snippet**. Divergence D-4 removes the leak and keeps the shape.
17. **(Q18)** The auth scheme match is **case-insensitive**. `Authorization: token <jwt>` works.
    `Authorization: Bearer <jwt>` does not.
18. **(Q19)** Favoriting an already-favorited article, unfavoriting a non-favorited one, following
    an already-followed user, and unfollowing a non-followed user are all **idempotent**.
19. **(Q20)** The 404 message text is machine-specific because of the path leak, so it cannot be
    compared across machines. D-4 makes it comparable.
20. **(Q21)** `PUT /api/user` returns a **new token**. After a username change the token payload
    carries the new username.
21. **(Q22)** Logging in with an unknown email returns 401, **identical** to a wrong password. The
    response does not distinguish the two.
22. **Domain errors** are `400 { message, error: "Bad Request", statusCode: 400 }`: `"Cannot follow
    yourself"`, `"You cannot edit article from other authors"`, `"You cannot delete comment of
    different user"`, `"This email is already used"`, `"Article with same title already exist"`.
    Auth failures are `401 { message: "Unauthorized", statusCode: 401 }`.

## 1. Target state

- **Express 5** (`express@^5`) + TypeScript. **Zero** `@nestjs/*` in `package.json`.
- **Prisma 7** retained, provider switched to `postgresql`.
- **RealWorld JSON contract preserved** across all 19 routes: same status codes, same key names,
  same key order, same `null` vs `""` handling, same error bodies. The five documented
  divergences (D-1 to D-5 in `specs/api/contract.md`) are the only differences, and **D-5 still
  needs an owner decision** before release.
- **Auth scheme remains `Token <jwt>`** — not `Bearer`. The OpenAPI document declares it.
- Global prefix `/api` retained; Swagger UI served at `/api`.
- **Postgres on RDS**; Prisma migrations run as an ECS task before the service update.
- **AWS**: ECR image (multi-stage Dockerfile) → ECS Fargate → ALB → RDS Postgres. Secrets from
  Secrets Manager, injected as task-definition environment, never committed.

## 2. Repository layout after the program

```text
PLAN.md  AGENTS.md
.factory/droids/*.md            # the fleet (23 Task-callable subagents)
.factory/skills/*/SKILL.md      # per-stage procedures
.factory/commands/*.md          # /migrate, /review-pr, /eval, /fleet-status
.factory/scripts/*.sh           # deterministic steps agents call instead of thinking
specs/INDEX.md
specs/legacy/legacy-api-contract.json   # machine-checkable inventory of today's API
specs/legacy/legacy-api-contract.md
specs/api/realworld-express.openapi.yaml # target contract (CI diff gate)
specs/api/contract.md
specs/adr/000N-*.md              # architecture decisions
specs/interfaces/*.ts            # shared contracts (landed first, everyone imports)
specs/testing/regression-plan.md
specs/ownership.yaml             # path globs -> owning slice
tests/e2e/                       # Playwright API regression suite
.github/workflows/               # ci, regression, security, docker, droid-review, deploy
infra/aws/                       # Dockerfile, .dockerignore, ECS task def, RDS/ALB, ECR pipeline
evals/scores.jsonl  evals/reports/  evals/proposals/
```

## 3. The fleet

| # | Droid | Phase | Mode | Tools | In → Out |
| --- | --- | --- | --- | --- | --- |
| 1 | `preflight-security-auditor` | 0 | triage only | read, gh, npm audit | secret/dep/license scan findings → `reports/security/preflight.md` |
| 2 | `discovery-analyst` | 1 | research | read | NestJS app → `specs/legacy/legacy-api-contract.json` + md (all 19 routes, schemas, auth, errors) |
| 3 | `contract-spec-writer` | 1 | write | read/write | legacy contract → `specs/api/realworld-express.openapi.yaml` + `specs/api/contract.md` |
| 4 | `architecture-architect` | 1 | write | read/write | → `specs/adr/*` (layering, error envelope, validation, auth middleware, config, test seams) |
| 5 | `test-strategist` | 1 | write | read/write | → `specs/testing/regression-plan.md` (Playwright fixtures, seed, parity gates) |
| 6 | `spec-integrator` | 1 | write | read/write | merges 2–5 → `specs/INDEX.md`, resolves conflicts, no dangling contracts |
| 7 | `platform-implementer` | 2 | code+commit | read/write/git | Express app factory, config, error middleware, Prisma bootstrap, health, graceful shutdown, OpenAPI serving, **`specs/interfaces/*` first** |
| 8 | `auth-implementer` | 2 | code+commit | read/write/git | register/login, JWT verify, `Token` scheme, argon2, current-user endpoints |
| 9 | `feature-implementer` | 2 | code+commit | read/write/git | one vertical slice per invocation: articles / comments / profiles+tags |
| 10 | `regression-suite-engineer` | 2 | code+commit | read/write/git | Playwright API suite (19 routes), fixtures, seed, golden-JSON snapshots |
| 11 | `ci-engineer` | 2 | code+commit | read/write/git | GH Actions matrix, npm scripts, caches, Playwright config, coverage gate |
| 12 | `container-aws-engineer` | 2 | code+commit | read/write/git | Dockerfile, .dockerignore, ECS task def, ALB, RDS, ECR push, health checks, secrets wiring |
| 13 | `docs-engineer` | 2 | code+commit | read/write/git | README rewrite (it is stale), env table, runbook, API parity table |
| 14 | `code-reviewer` | 3 | read-only | gh, read | reviews the PR's commits (`gh pr diff` + commit list), posts inline findings; local `/review` skill for depth |
| 15 | `spec-conformance-reviewer` | 3 | read-only | gh, read | PR vs its slice spec → acceptance checklist verdict |
| 16 | `security-reviewer` | 3 | read-only | gh, read | STRIDE/OWASP pass on the diff; only what CI can't decide |
| 17 | `fix-implementer` | 3 | code+commit | read/write/git | takes findings 14–16, fixes, pushes to the same branch |
| 18 | `merge-coordinator` | 3 | merge | gh | squash-merges to `develop` in dependency order, auto-advances dependent PRs |
| 19 | `release-manager` | 4 | write | git, gh | `release/*` → PR to `main`, tag, release notes |
| 20 | `deploy-operator` | 4 | run | gh, aws cli, docker | ECR build/push → migration task → ECS update → ALB smoke → rollback on failure |
| 21 | `eval-agent` | 5 | read + report | gh, read | scores every PR/agent → `evals/scores.jsonl`, `evals/reports/<agent>.md`, proposed prompt diffs |
| 22 | `evolution-agent` | 5 | write via PR | read/write/git | mines failure patterns, rewrites droid prompts/skills as a PR a human approves |
| 23 | `template-extractor` | 6 | write | read/write/git | fleet → reusable template repo + Factory plugin (`.factory-plugin/` with droids/skills/commands/hooks) |

Orchestration: a **Factory workstream** (the `Migration` starter) is the primary driver for phases
1–2. The repo droids above are the roles its agents assume, and `.factory/workstreams/` holds the
goal the orchestrator is given. **Factory Missions are deprecated**, so `droid exec --mission -f
`.factory/missions/phase-1.md` stays only as the headless fallback. Phases 3–6 are driven by a
thin `.factory/scripts/fleet.sh` that fans out `droid exec` runs (parallel `&` + wait, `-o json`
parsed into a ledger) and drives `gh` for PR/merge actions.

Each droid file carries `<!-- droid-version: X.Y.Z -->` so eval score deltas are attributable to a
prompt revision.

## 4. Gitflow and worktree mechanics

```text
main          production, released
  └─ release/x.y.z
       └─ develop
            └─ feature/<slice>
```

- One worktree per slice: `git worktree add .worktrees/<slice> -b feature/<slice> develop`.
  Agents run with `droid exec --cwd .worktrees/<slice>`. Droid's own `-w/--worktree` flag is used
  when Droid-managed isolation is wanted instead.
- Slice agents push `feature/<slice>` and open PRs with `gh pr create --base develop`.
- The reviewer posts findings on the PR; the fixer pushes to the same branch; the merge coordinator
  squash-merges.
- **Interface-first landing**: `platform-implementer` lands `specs/interfaces/*` +
  `specs/ownership.yaml` on `develop` before any slice starts. Every slice agent imports those
  files and never edits another slice's paths. CI enforces it: a PR touching a path owned by another
  slice fails the ownership check and names the owner.
- **Contract gates**: `specs/api/realworld-express.openapi.yaml` is the baseline. CI diffs the
  served OpenAPI against it and fails on drift.

## 5. Deterministic work moved into CI (zero agent tokens)

`lint` (ESLint + Prettier) · `typecheck` (`tsc --noEmit`) · `unit` · **`regression`** (Playwright
API suite against a Postgres service container) · `openapi-lint` + `openapi-diff` · `golden-json`
diff · `contract-ownership` check · `prisma validate` + `migrate status` + migration dry-run ·
`npm audit` policy + license check · `gitleaks` secret scan · `trivy` image scan · `syft` SBOM +
`dependency-review` · coverage gate · Docker build + image smoke · Playwright traces/screenshots on
failure · `droid-review.yml` (Factory-AI/droid-action, automatic review on every PR) · deploy
workflow (ECR → migration task → ECS → ALB smoke → rollback).

Tokens are spent only where judgment is required: code review, spec conformance, security triage of
findings, PR narratives, eval judging, failure diagnosis.

## 6. Regression testing strategy

Playwright **API** suite (`tests/e2e`, `request` context, no browser) covering all 19 routes, plus one
browser spec for the Swagger UI. Fixtures: isolated Postgres schema per worker, seeded via Prisma,
JWT minted directly. Gates: response-schema validation against the OpenAPI contract, golden-JSON
snapshots per route, auth and permission negatives, pagination and filter edges. Runs in GitHub
Actions on every PR, so it burns no agent tokens.

## 7. Eval harness

Deterministic scorecard per agent, from artifacts that exist after phase 2:

- CI first-pass rate
- PR merge / acceptance rate
- regressions attributable to the slice
- severity-weighted review findings per KLOC
- spec-conformance score (LLM judge on sampled PRs + checklist)
- branch → merge cycle time
- tokens per merged PR (`droid analytics effectiveness` + session metadata)

Output: `evals/scores.jsonl` + per-agent markdown report + **proposed prompt diffs**. A human approves
prompt changes via PR to `.factory/droids/`. Droid `version` tags attribute score deltas to a
prompt revision.

## 8. Templatization (phase 6)

Extract the fleet into (a) a template repo with `{{stack}}` / `{{target}}` placeholders and a
bootstrap script, (b) a Factory **plugin** (`.factory-plugin/droids|skills|commands/hooks`)
installable via `droid plugin install`, (c) a marketplace entry via
`droid plugin marketplace add`, (d) docs: how to run the fleet on another repo, cost guide,
checklist.

## 9. Flow

```mermaid
flowchart TD
  P0[Phase 0 preflight scan] --> P1a[discovery-analyst]
  P1a --> P1b[contract-spec-writer]
  P1a --> P1c[architecture-architect]
  P1a --> P1d[test-strategist]
  P1b --> P1e[spec-integrator]
  P1c --> P1e
  P1d --> P1e
  P1e --> P2base[platform-implementer: interfaces + core]
  P2base --> S1[auth-implementer]
  P2base --> S2[feature-implementer: articles]
  P2base --> S3[feature-implementer: comments]
  P2base --> S4[feature-implementer: profiles/tags]
  P2base --> S5[regression-suite-engineer]
  P2base --> S6[ci-engineer]
  P2base --> S7[container-aws-engineer]
  P2base --> S8[docs-engineer]
  S1 --> PR[PR to develop]
  S2 --> PR
  S3 --> PR
  S4 --> PR
  S5 --> PR
  S6 --> PR
  S7 --> PR
  S8 --> PR
  PR --> REV[code-reviewer + spec-conformance + security]
  REV --> FIX[fix-implementer]
  FIX --> MERGE[merge-coordinator]
  MERGE --> REL[release-manager: develop to main]
  REL --> DEP[deploy-operator: ECR, ECS, RDS, ALB]
  MERGE --> EVAL[eval-agent: scorecard]
  EVAL --> EVO[evolution-agent: prompt PRs]
  EVO --> TEMPL[template-extractor: template repo + plugin]
  DEP --> TEMPL
```

## 10. Risks and owner actions

- **GitHub Actions are disabled on this repo** (per PR #1). The owner must enable them. Without it no
  CI gate runs, and phases 2 onward lose their safety net. **This is the top blocker.**
- **No Docker daemon on the developer machine.** The Docker client is installed, but there is no
  `dockerd`, no `/var/run/docker.sock`, and no `docker compose`. Local verification runs on the host
  with Node 22 (`/opt/homebrew/opt/node@22/bin`) or in GitHub Actions once the owner enables it.
  The container and AWS slices therefore verify in CI, not through a local `docker build`.
- **SQLite → Postgres semantics** (case sensitivity, `autoincrement` vs `SERIAL`, date handling,
  `Prisma` `P2025`) — parity tested in CI against real Postgres; the migration is the first code
  change.
- **D-5 needs an owner decision.** Postgres `contains` is case-sensitive where the SQLite filter
  was not, so the `author` and `favorited` filters change behavior for mixed-case usernames. The
  migration reproduces the Postgres behavior and records it as a divergence. The owner decides
  whether to accept it or to restore case-insensitive matching with an explicit
  `mode: 'insensitive'` filter.
- **Express 5 changes**: async error propagation, path-to-regexp v8 wildcard syntax (`*` →
  `/*splat`), `req.query` getter semantics. Express 5 is pinned; adapters are written for it.
- **GitHub API rate limits** with many parallel agents. The fleet uses `gh` sparingly, caches, and
  spreads review fan-out.
- **PR #1** (`thrilldavis`, CI): adopt as the CI baseline if it goes green; otherwise supersede it
  with the `ci-engineer` workflow. It is another author's work — it is not closed or rewritten
  without the owner's call.
- **Public repo**: no secrets committed; `.env` stays ignored; deploy uses GH environment secrets.
- **Fork-based collaboration.** The executing account (`william-lee-transfer`) has read-only access
  to the upstream. Branches are pushed to the fork and PRs are opened against the upstream. If the
  owner grants write access, point `origin` at the upstream and the workflow is unchanged.

## 11. Acceptance criteria for the program

1. `npm ls @nestjs/*` resolves nothing; the app runs on Express 5 and serves all 19 routes with the
   same JSON as the legacy app, except for the divergences recorded in `specs/api/contract.md`.
   D-4 and D-5 are approved by the owner before release.
2. The served OpenAPI matches `specs/api/realworld-express.openapi.yaml`; the diff gate is green.
3. The Playwright regression suite passes in GitHub Actions on every PR; a deliberately broken
   response fails it.
4. `develop` carries the migration via reviewed, squashed PRs; `main` holds the released Express app.
5. The AWS path is defined and scripted: image builds, ECR push, migration task, ECS service healthy
   behind the ALB, smoke test green, rollback documented.
6. `evals/scores.jsonl` scores every agent that opened a PR; at least one prompt-evolution PR is
   merged and its effect is measurable on the next batch.
7. The fleet runs from a clean clone of the template: one bootstrap command produces the same droids,
   skills, CI and specs skeleton.

## 12. Execution log

| Step | Status |
| --- | --- |
| 1. Clone to `~/Desktop/nestjs-realworld` | done |
| 2. `develop` from `main` | done |
| 3. Legacy app booted and exercised with `curl`; 19 routes and 22 quirks recorded | done |
| 4. PLAN.md, AGENTS.md, the 23-droid fleet, the 7 skills, the 4 commands, the scripts, and the spec set | written; landed by this pull request |
| 5. `chore/plan` branch from `develop`, one commit with the `Co-authored-by: factory-droid[bot]` trailer, pushed to the fork, PR opened against upstream `main` | this pull request |
| 6. Phase 2 and later | blocked: nothing runs until this plan PR is merged |

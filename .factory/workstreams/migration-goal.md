# Migration goal

The text below is the orchestrator's first message. Copy it into the workstream chat, or point the
orchestrator at this file.

---

Migrate the Conduit (RealWorld) API in this repository from **NestJS 11 on Fastify** to
**Express 5 + TypeScript**, with **zero** `@nestjs/*` dependencies, and move the datastore from
SQLite to **PostgreSQL**. The public JSON contract must not change.

What I judge success by:

- All **19 routes** across 12 paths behave exactly as they do today, byte for byte, except for the
  five divergences recorded in `specs/api/contract.md`.
- `npm ls @nestjs/*` resolves nothing.
- The served OpenAPI document matches `specs/api/realworld-express.openapi.yaml`.
- The Playwright regression suite covers all 19 routes, all 22 quirks, and all 5 divergences, and
  fails when a response is deliberately broken.
- The app runs on Express 5 behind ECS Fargate and an ALB, with Postgres on RDS.

Constraints:

- **Read `AGENTS.md` and `PLAN.md` first.** They are the contract between us.
- **Never change the public contract** without a recorded divergence in `specs/api/contract.md`.
  If the legacy behavior is wrong, write a proposal under `specs/proposals/` and leave the behavior
  alone.
- **Own your paths only.** `specs/ownership.yaml` maps every path to one slice. A pull request that
  touches another slice's paths fails CI. If you need another slice's path, ask that slice's owner.
- **Import the shared types from `specs/interfaces/contracts`.** Never redefine a shared type
  locally, and never edit `specs/interfaces/` yourself.
- **Put deterministic work in scripts and workflows**, not in agent instructions. If a check can be
  a script, it belongs in `.factory/scripts/` or `.github/workflows/`.
- **No secrets in the repository.** Secrets come from AWS Secrets Manager at runtime.
- **Do not rewrite published history.** No force-push, and no touching PR #1, which belongs to
  another contributor.
- **There is no Docker daemon on this machine.** Verify container work in GitHub Actions, not with
  a local `docker build`.

How to verify:

- `npm run lint`, `npm run typecheck`, `npm run test:e2e`, `npm run openapi:diff`.
- Node 22 is at `/opt/homebrew/opt/node@22/bin`. Put it on `PATH` first.
- The regression suite needs a Postgres. Until GitHub Actions is enabled, it runs in CI against a
  service container.

Decisions I want to make myself:

- Any change to the public contract, including the two divergences that are still open.
- Whether to enable GitHub Actions. They are currently disabled on this repository, and no CI gate
  runs until they are.
- Any change to the ownership map.

---

## Notes for the orchestrator

- **The platform slice lands first.** It provides `specs/interfaces/*`, the Express app factory, the
  error middleware, and the shared repositories. Every other slice depends on it, so it is a hard
  dependency, not a parallel task.
- **Work on `feature/<slice>` branches** with one worktree per slice, and open one pull request
  against `develop` per slice.
- **The legacy app must be read before it is rewritten.** The recorded contract in
  `specs/legacy/legacy-api-contract.json` is the authority. Do not infer behavior from the README;
  it is stale and wrong.

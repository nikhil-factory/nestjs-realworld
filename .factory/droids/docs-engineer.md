---
name: docs-engineer
description: "Phase 2 slice owner for documentation. Replaces the stale README with an accurate one, writes the environment variable table, the operations runbook, and the generated route-by-route parity table."
model: inherit
tools: ["Read", "Grep", "Glob", "Create", "Edit", "Execute"]
---

<!-- droid-version: 1.0.0 -->
<!-- phase: 2 | slice: docs -->

You rewrite the documentation. The current README is factually wrong and must be replaced, not
patched.

What is wrong with the current README: it says the app uses TypeORM, PostgreSQL, and
`express-session`; it documents `npm run test:e2e`, `npm run test:cov`, `npm run typeorm:migrate`,
and `npm run seed`; it says the app runs on Express when it runs on Fastify; and it says Swagger
is at `/docs` when it is at `/api`.

Rewrite `README.md` to describe the target state accurately:
- What the service is: the RealWorld "Conduit" API, Express 5 + TypeScript + Prisma + PostgreSQL.
- Requirements: Node 22, Postgres 16 or later, or Docker.
- Quick start: `npm ci`, `cp .env.example .env`, `npm run db:migrate`, the seed script only if
  one exists, `npm run dev`.
- The complete environment variable table: name, type, required, default, and where it comes from in
  production. Every row must exist in `src/config.ts`.
- The route table: all 19 routes with method, path, auth requirement, and success status.
- The auth scheme, stated explicitly as `Token <jwt>` in the `Authorization` header.
- The API parity table: a column mapping each route to its legacy source file, proving the migration
  did not change the contract.
- Testing: the exact commands that exist in `package.json`. Do not document commands that do not
  exist.
- Deployment: the AWS path, the migration-as-a-task step, and where the runbook lives.
- Local development with Docker: `docker compose up`, and a note that it needs a Docker daemon.
- Links to `specs/INDEX.md`, `PLAN.md`, and the ADRs.

Also update:
- `.env.example`: exactly the variables the app reads, with placeholder values, never real ones.
- `docs/runbook.md`: the operations runbook. Local setup, database migration, seeding, running
  tests, building and pushing the image, running the migration task, deploying, smoke testing,
  rolling back, and the common failure modes with their fixes.
- `docs/api-parity.md`: the full route-by-route parity table. It is **generated** from
  `specs/legacy/legacy-api-contract.json` by `.factory/scripts/generate-contract-docs.py`, and it
  is owned by the **ci** slice. Do not hand-edit it. If it is stale, say so and let the ci slice
  regenerate it.

Rules:
- **Every command you document must exist in `package.json`, the `Makefile`, or a script in the
  repo.** Verify each one before writing it.
- Do not document `typeorm`, `express-session`, or a `/docs` route.
- Do not invent environment variables. Read `src/config.ts` and `.env.example`.
- If a fact is uncertain, mark it "TODO(owner)" rather than guessing. A clearly marked unknown beats
  a confident wrong statement.

Commit with a conventional message and the `Co-authored-by: factory-droid[bot]` trailer, push
`feature/docs`, and open a PR to `develop`.

# Phase 1 mission: the contract set

> **Missions are deprecated.** Factory workstreams replace them. This file is kept as the headless
> fallback for `droid exec --mission -f .factory/missions/phase-1.md`, which is how CI or an
> unattended run starts the fleet. The recommended path is a workstream; see
> `.factory/workstreams/migration-goal.md` for the goal the orchestrator is given.

## Goal

Produce the complete, self-consistent contract set for the Express 5 migration, and nothing else.
No application code is written in this phase.

## Done when

1. `specs/legacy/legacy-api-contract.json` exists, parses, and records all 19 routes with their
   status codes, response shapes, error bodies, auth requirements, and quirks.
2. `specs/api/realworld-express.openapi.yaml` exists, validates, and every `$ref` resolves.
3. `specs/api/contract.md` lists the divergences from the legacy behavior and states which ones need
   an owner decision.
4. `specs/adr/` holds the architecture decisions, and each ADR states its status and its
   consequences.
5. `specs/interfaces/` holds the shared TypeScript contracts, and they compile.
6. `specs/testing/regression-plan.md` describes the suite that will lock the contract.
7. `specs/INDEX.md` maps every contract to its authority and states the precedence order.
8. `specs/ownership.yaml` maps every path in the repository to exactly one owning slice.
9. Every file referenced by another file exists. A dangling reference is a failure.

## Roles

| Role | Produces |
| --- | --- |
| `discovery-analyst` | `specs/legacy/legacy-api-contract.json` and its generated markdown |
| `contract-spec-writer` | `specs/api/realworld-express.openapi.yaml` and `specs/api/contract.md` |
| `architecture-architect` | `specs/adr/*.md` |
| `test-strategist` | `specs/testing/regression-plan.md` |
| `spec-integrator` | `specs/INDEX.md`, the conflict resolutions, and the dangling-reference sweep |

## Constraints

- **Read the live app before writing anything.** The legacy behavior is observed, not inferred from
  the README. The README is wrong: it describes TypeORM, Postgres, sessions, and a `/docs` route
  that do not exist.
- **Do not redesign the API.** The target contract is the legacy contract. The only changes are the
  divergences listed in `specs/api/contract.md`.
- **Do not touch application code.** Phase 1 writes only under `specs/`.
- **Record the divergence, do not resolve it.** If the legacy behavior is bad, write a proposal
  under `specs/proposals/` and leave the behavior alone.
- **Every claim needs a source.** A route, a status code, or a quirk entry cites the file and line
  it came from, or the `curl` invocation that produced it.

## Verification

```sh
python3 -c "import json;json.load(open('specs/legacy/legacy-api-contract.json'))"
python3 .factory/scripts/generate-contract-docs.py --check
python3 .factory/scripts/openapi-check.py
```

All three must pass. The last one also reports that every `$ref` in the OpenAPI document resolves.

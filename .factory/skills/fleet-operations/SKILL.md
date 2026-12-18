---
name: fleet-operations
description: Run and observe the multi-agent migration fleet across phases, worktrees, pull requests, and merges. Use when starting the fleet, checking its progress, or advancing it to the next phase.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Execute
version: 1.0.0
user-invocable: true
---

# Fleet Operations

## Model

The fleet is a set of droids, each with a narrow role and a narrow tool policy.

| Phase | Droids | Output |
| --- | --- | --- |
| 0 | preflight-security-auditor | a risk report |
| 1 | discovery, contract, architecture, test, integrator | the spec set |
| 2 | platform, auth, feature, regression, ci, aws, docs | reviewed PRs |
| 3 | code, conformance, security reviewers, fixer, merger | merged PRs |
| 4 | release, deploy | a tagged release and a smoke-tested deployment |
| 5 | eval, evolution | scorecards and prompt proposals |
| 6 | template-extractor | a template repo and a plugin |

## Running a phase

Phases 1 and 2 run under a Factory Mission:

    droid exec --mission -f .factory/missions/phase-1.md -o json

Phases 3 to 6 run under the fleet script:

    .factory/scripts/fleet.sh phase3      # fan the reviewers out over the open PRs
    .factory/scripts/fleet.sh status      # ledger, PR table, CI state
    .factory/scripts/fleet.sh merge       # merge what is ready

Each slice runs in its own worktree:

    git worktree add .worktrees/<slice> -b feature/<slice> develop
    droid exec --cwd .worktrees/<slice> -f .factory/prompts/<slice>.md -o json

## Observing

The ledger is `.fleet/ledger.jsonl`. One line per agent run:

    {"phase":2,"agent":"auth-implementer","slice":"auth","branch":"feature/auth","pr":42,"started":"2026-01-01T00:00:00Z","ended":"2026-01-01T00:12:00Z","status":"ok","exit":0}

`.factory/scripts/fleet.sh status` prints the ledger summary, the open PRs, and the CI state.

## Advancing a phase

A phase is done when its exit condition holds:

- Phase 1: the spec set exists, the OpenAPI operation count matches the legacy route count, and
  `specs/ownership.yaml` covers `src/` with no unowned path.
- Phase 2: every slice PR is open, green, and reviewed.
- Phase 3: every slice PR is merged to `develop`, and `develop` is green.
- Phase 4: the release tag exists and the ALB smoke test passed.
- Phase 5: `evals/scores.jsonl` has one line per agent that opened a PR.
- Phase 6: the bootstrap script runs on a clean clone.

## Rules

- One agent, one slice, one branch. Parallel agents never share a worktree.
- Agents never merge their own PR. A human merges prompt changes.
- GitHub API rate limits are a real constraint. Spread the review fan-out and cache what you can.
- If a phase's exit condition is not met, stop and report. Do not advance on hope.

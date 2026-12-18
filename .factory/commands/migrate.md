---
description: Run the NestJS to Express 5 migration program for this repository
argument-hint: [phase]
---

Execute the migration program defined in `PLAN.md` for this repository.

Target phase: `$ARGUMENTS`. If no phase is given, run phase 1, the specification phase.

Read `PLAN.md`, `AGENTS.md`, and `specs/INDEX.md` before starting.

Rules:
- Use the droids in `.factory/droids/`. Delegate with the Task tool, one droid per role.
- Phases 1 and 2 run under a Factory Mission: `droid exec --mission -f <mission file> -o json`.
  Phases 3 to 6 run under `.factory/scripts/fleet.sh`.
- One slice, one branch, one worktree: `feature/<slice>` off `develop`.
- Do not implement anything yourself that a droid owns. Your job is to start the fleet, keep it
  unblocked, and report.
- Do not merge to `main`. `develop` only.
- Do not touch PR #1, which belongs to another author.
- When the phase exit condition in `PLAN.md` is met, stop and report the evidence.
- When it is not met, report exactly what is blocking.

# Workstreams

Factory workstreams are the current orchestration mechanism for this program. Missions are
deprecated; this directory holds what a workstream orchestrator needs.

| File | Purpose |
| --- | --- |
| `migration-goal.md` | The goal the orchestrator is given as its first message, plus the constraints and the definition of done. |

## How to start

1. In the Factory app, create a workstream with the **Migration** starter.
2. Run it on this computer (Local), with the working directory `/Users/coding-com/Desktop/nestjs-realworld`
   and the branch `develop`.
3. Give the orchestrator the goal in `migration-goal.md`.

The orchestrator splits the goal into tasks and starts an agent for each. The repo droids in
`.factory/droids/` are the roles those agents assume, and the skills in `.factory/skills/` are the
per-stage procedures they follow.

## Where the phase boundaries are

| Workstream task | Fleet role | Output |
| --- | --- | --- |
| Contract the legacy API | `discovery-analyst` | `specs/legacy/legacy-api-contract.json` |
| Write the target contract | `contract-spec-writer` | `specs/api/*` |
| Decide the architecture | `architecture-architect` | `specs/adr/*` |
| Plan the regression suite | `test-strategist` | `specs/testing/regression-plan.md` |
| Integrate the spec set | `spec-integrator` | `specs/INDEX.md` |
| Implement the platform | `platform-implementer` | the Express app factory and `specs/interfaces/*` |
| Implement the slices | `auth-implementer`, `feature-implementer` | one vertical slice each |
| Build the suite, CI, container, docs | `regression-suite-engineer`, `ci-engineer`, `container-aws-engineer`, `docs-engineer` | their own paths |
| Review | `code-reviewer`, `spec-conformance-reviewer`, `security-reviewer` | findings on the pull requests |
| Fix | `fix-implementer` | the fixes |
| Merge | `merge-coordinator` | squashed pull requests into `develop` |

Phases 3 to 6 are driven headlessly by `.factory/scripts/fleet.sh`.

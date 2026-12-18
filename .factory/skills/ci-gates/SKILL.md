---
name: ci-gates
description: Turn a repeated agent instruction into a deterministic CI gate. Use when a check can be a script or a workflow instead of an agent step.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Create
  - Edit
  - Execute
version: 1.0.0
user-invocable: true
---

# CI Gates

## The rule

**If a check can be a script or a workflow, it is not an agent step.** Agents cost tokens and are
non-deterministic. A gate that always runs the same way belongs in CI.

## When to use

When you notice an agent instruction of the form "check that X", "verify that Y", "make sure the
response has Z". That instruction is a CI job in disguise.

## Gate inventory

| Gate | Implementation | Fails when |
| --- | --- | --- |
| Lint | ESLint plus Prettier | Style or static errors |
| Typecheck | `tsc --noEmit` | A type error |
| Unit | the unit runner | A unit test fails |
| Regression | Playwright API suite | A route deviates from the contract |
| OpenAPI lint | a spec linter | The document is invalid |
| OpenAPI diff | served document against baseline | The contract drifted |
| Golden JSON | snapshot diff | A response body changed |
| Ownership | `.factory/scripts/ownership-check.sh` | A PR touched another slice's path |
| Migration status | `prisma migrate status` | The schema is out of sync |
| Audit | `npm audit` | A high or critical CVE |
| Licenses | a license allowlist | A forbidden license appears |
| Secrets | gitleaks | A credential-shaped string is committed |
| Image | trivy and syft | A known vulnerability or an unknown SBOM |
| Smoke | container boot and health check | The image does not start |

## Instructions

1. Write the check as a script under `.factory/scripts/` or as an npm script, so it runs the same
   locally and in CI.
2. Wire it into a workflow job. Every job gets an explicit timeout. Every action is pinned to a
   version.
3. Make the failure message actionable. Name the file, the line, and the expected value.
4. Never add `continue-on-error` to a contract gate.
5. Set a concurrency group per branch so superseded runs cancel.

## Completion criteria

- The gate runs in CI and fails the build when the condition is met.
- The gate can also be run locally with one command.
- The failure message tells the reader what to do next.

## Anti-patterns

- Do not implement a gate as an agent instruction in a prompt.
- Do not write a custom scanner when a standard tool does the job.
- Do not report a gate as green when the workflow never ran because Actions are disabled.

---
name: contract-authoring
description: Turn a legacy API inventory into a target OpenAPI document and contract notes without redesigning the API. Use when writing or updating an OpenAPI baseline that a CI diff gate will enforce.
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

# Contract Authoring

## When to use

When a machine-checkable API contract is needed as the baseline for a CI gate.

## Instructions

1. Read the legacy inventory in full: `specs/legacy/legacy-api-contract.json`.

2. Write the OpenAPI document. The rules that make a restatement faithful:
   - The target restates observed behavior. It does not redesign the API.
   - Preserve the exact status codes, including 200 on create and delete.
   - Preserve key sets, key order, and nullability. `null` and `""` are different.
   - Preserve the auth scheme exactly. An `apiKey` header scheme named `Token` is not
     `http`/`bearer`.
   - Preserve the base path and the documentation mount point.
   - Give every operation a stable `operationId`. Changing one later breaks the diff gate.
   - Use `security: []` for public routes, `[{ Auth: [] }]` for required auth, and
     `[{ Auth: [] }, {}]` for optional auth.

3. Write the prose contract: auth, error envelopes, pagination semantics, and a route table that
   maps each operation to its source location.

4. Verify:
   - the document parses as YAML
   - the operation count equals the legacy route count
   - every legacy route id appears exactly once

5. Register the document as the CI baseline. The diff gate compares the **served** document against
   this file, so the served document must be generated from the same source, not hand-written twice.

## Completion criteria

- The operation count matches the legacy route count.
- The document parses and passes an OpenAPI linter.
- The diff gate is wired and green against the current implementation.

## Anti-patterns

- Do not "fix" the contract while documenting it. A contract change is its own decision with its own
  ADR and its own version bump.
- Do not omit a route because it is trivial or deprecated. Deprecation is a decision, not an
  omission.

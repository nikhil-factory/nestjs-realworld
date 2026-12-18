---
name: legacy-discovery
description: Inventory an existing HTTP API before migrating it. Use when you need a machine-checkable record of routes, schemas, auth, status codes, error bodies, and runtime quirks.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Execute
version: 1.0.0
user-invocable: true
---

# Legacy Discovery

## When to use

Before changing any framework, code generator, or HTTP stack, produce a record of the API as it
behaves **today**. This skill produces that record.

## Instructions

1. Enumerate the route handlers.
   - NestJS: `grep -rn -E '@Controller|@Get|@Post|@Put|@Delete|@Patch|@HttpCode' src --include='*.controller.ts'`
   - Express: `grep -rn -E 'router\.(get|post|put|delete|patch)\(' src`
   - Any framework: also read the bootstrap file for the global prefix, the validation pipeline,
     the exception filters, and the documentation mount point.

2. For each route, record:
   - method and full path including any global prefix
   - auth requirement: none, optional, or required, plus the exact header scheme
   - success status code
   - request body shape and validation rules
   - response body shape, including key order and nullability
   - error responses, with exact status codes and exact message strings

3. Read the service or handler **implementation**, not just the signature. Capture:
   - ordering (which column, ascending or descending)
   - clamping and defaults, for example a maximum page size
   - filter semantics, substring versus exact
   - idempotency of mutating operations
   - the exact strings of domain errors

4. Hunt for quirks. A quirk is a behavior a reasonable engineer would "fix" during a rewrite and
   thereby break parity. Look for:
   - empty response objects on delete
   - 200 used for create instead of 201
   - `null` in one DTO and `""` in another for the same concept
   - silently sorted arrays
   - clamped or truncated inputs
   - idempotent mutations
   - errors that carry a message rather than a code

5. Write two files:
   - `specs/legacy/legacy-api-contract.json`: the machine-checkable form
   - `specs/legacy/legacy-api-contract.md`: the human-readable form

6. Count the routes and state the count in both files.

## Completion criteria

- Every route has an entry, and the count is stated.
- Every error message is quoted character for character from the source.
- Every quirk has an id, the route it applies to, and the behavior described concretely.
- Ambiguities are stated as ambiguities, not resolved by guessing.

## Anti-patterns

- Do not trust the README. It is documentation, not behavior.
- Do not record the *intended* contract. Record the *observed* one.
- Do not summarize errors as "400 on invalid input". Quote the body.

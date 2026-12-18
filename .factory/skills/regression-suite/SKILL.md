---
name: regression-suite
description: Build and maintain a Playwright API regression suite that locks an HTTP contract. Use when creating regression coverage, adding a route's tests, or diagnosing a flaky suite.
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

# Regression Suite

## When to use

When a contract must be enforced on every pull request without spending agent tokens.

## Instructions

1. **Use the API surface, not a browser.** Playwright's `request` fixture is enough for an HTTP
   contract. A browser is only for the one spec that proves the documentation UI renders.

2. **Isolate the database.** One Postgres schema per worker, named after the worker index, created
   before the run and dropped after. Never share a schema between workers.

3. **Seed deterministically.** Fixed timestamps and fixed fixture data. A snapshot that depends on
   `Date.now()` is a flaky snapshot.

4. **Mint tokens directly.** Sign the JWT in the test process with the same secret and payload
   shape as production. Do not make the suite depend on the register and login endpoints being
   correct, or a broken auth implementation hides behind a green suite.

5. **Gate on four things per route:** status code, schema against the OpenAPI contract, golden JSON
   snapshot, and the route's quirks.

6. **Normalize before comparing.** Ids, dates, and tokens are volatile. Normalize them, or the
   suite fails on every run.

7. **Name the quirk tests.** Put the quirk id in the test title, so a dropped quirk is visible in
   the test list.

8. **Prove the gate bites.** Before merging, break one response deliberately, confirm the suite
   fails, then revert and confirm it passes. Report both observations. A suite that has never failed
   proves nothing.

9. **Keep it deterministic.** No test depends on another's state or on execution order. Unique
   usernames per test via a run-scoped seed.

## Completion criteria

- Every route in the contract has a test.
- Every quirk has a named test.
- The suite passes twice in a row with no flakes.
- The deliberate-break check is documented in the PR.

## Anti-patterns

- Do not assert on a whole response body without normalizing volatile fields.
- Do not use `expect(response.ok).toBe(true)` where a specific status code is the contract.
- Do not write a test that would pass against a broken implementation.

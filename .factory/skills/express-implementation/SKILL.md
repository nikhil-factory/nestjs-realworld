---
name: express-implementation
description: Implement an Express 5 slice that reproduces an existing API's behavior byte-for-byte. Use when migrating a framework to Express, adding a vertical slice to an Express app, or writing route handlers against a fixed contract.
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

# Express Implementation

## When to use

When writing Express 5 handlers that must match a pre-existing contract exactly.

## Instructions

1. **Read the contract first.** The legacy inventory and the OpenAPI baseline are the source of
   truth. The old implementation is the source of truth for behavior the contract does not pin.

2. **Lay out the slice.**
   ```
   src/routes/<slice>/                     thin handlers: parse, call, respond
   src/services/<slice>.service.ts         the behavior
   src/repositories/<slice>.repository.ts  data access, when non-trivial
   ```
   Handlers depend on services. Services depend on repositories. Nothing depends on handlers.

3. **Wire the app correctly.**
   - The error handler is registered LAST, after every route.
   - Express 5 propagates rejected promises from async handlers to the error middleware. Use that.
     Do not wrap every handler in manual try/catch.
   - Path-to-regexp v8 changed wildcard syntax. A wildcard is `/*splat`, not `*`.
   - `req.query` is a getter in Express 5. Do not assign to it.

4. **Reproduce behavior, not just signatures.** Copy from the old implementation:
   - ordering and its direction
   - defaults and clamps
   - filter semantics, substring versus exact
   - idempotency
   - the exact error messages and their status codes

5. **Preserve the quirks.** If the old API returns `{}` on delete, return `{}`. If it returns 200
   on create, return 200. If one DTO emits `null` and another emits `""`, keep both. A rewrite
   that tidies these is a breaking change.

6. **Use the shared error type.** Throw a typed error from `specs/interfaces/errors.ts`. Never
   write a raw `res.status(...).json(...)` for an error. The error middleware renders the envelope.

7. **Map the ORM's not-found error.** Prisma `P2025` becomes the legacy 404 body through the
   shared mapping helper, so every slice produces the same 404.

8. **Verify.** Exercise every route in the slice with curl, including the negative cases, and diff
   the observed status codes and bodies against the contract entry. Paste the observations into the
   PR description.

## Completion criteria

- Every route in the slice returns the contract's status code and body.
- Every quirk touching the slice is preserved and covered by a test.
- The slice touches no path owned by another slice.

## Anti-patterns

- Do not introduce a new response shape "while you are in there".
- Do not let a framework helper leak into the response. The envelope is ours.
- Do not copy an old service without checking which behaviors the contract actually pins.

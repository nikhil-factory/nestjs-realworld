# ADR 0002: The error envelope and the error pipeline

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: every slice

## Context

The legacy app emits four distinct error shapes, and clients depend on all of them.

| Case | Status | Body | Key order |
| --- | --- | --- | --- |
| Domain rejection | 400 | `{"message":"...","error":"Bad Request","statusCode":400}` | message, error, statusCode |
| Unauthenticated | 401 | `{"message":"Unauthorized","statusCode":401}` | message, statusCode |
| Missing record | 404 | `{"statusCode":404,"message":"..."}` | statusCode, message |
| Unhandled error | 500 | `{"statusCode":500,"message":"Internal server error"}` | statusCode, message |
| Prisma error that escaped the filter | 500 | `{"statusCode":500,"code":"P2002","error":"Internal Server Error","message":"..."}` | statusCode, code, error, message |

The shapes are not uniform. The 400 has an `error` key and the 401 does not. The 404 puts
`statusCode` first and the 400 puts it last. A migration that "cleans this up" breaks clients, so
the shapes are reproduced exactly.

The legacy 404 body is a second problem: it is the raw Prisma error text, which contains an
absolute filesystem path and a source-code snippet with line numbers. That is an information
disclosure, and it is also machine-specific, so it cannot be compared byte for byte across
machines.

## Decision

### Typed errors, one renderer

`src/errors/` defines typed errors. Handlers and services throw them. Exactly one middleware
renders them.

```ts
export class DomainError extends Error {
  constructor(readonly message: string) { super(message); }
}

export class NotFoundError extends Error {
  constructor(readonly message: string) { super(message); }
}

export class UnauthorizedError extends Error {
  constructor(readonly message = 'Unauthorized') { super(message); }
}
```

The renderer maps each error class to the exact status code and body shape above. No handler or
service ever writes `res.status(...).json(...)` for an error. That rule is what keeps the shapes
consistent across six slices landing in parallel.

### The pipeline

Middleware order, top to bottom:

1. Request logger.
2. Body parser.
3. CORS.
4. Route handlers.
5. Error handler. Registered LAST, after every route.

Express 5 propagates a rejected promise from an async handler to the error middleware
automatically. Handlers do not need try/catch wrappers. The error middleware still handles thrown
synchronous errors.

### The 404 message

The 404 body keeps its shape, `{"statusCode":404,"message":"..."}`, and its status code. The
message no longer contains the absolute path or the source snippet. It ends with the same stable
sentence the legacy message ended with:

```
An operation failed because it depends on one or more records that were required but not found. No record was found for a query.
```

This is divergence D-4 in `specs/api/contract.md`. It removes an information disclosure while
keeping the JSON shape and the final sentence that clients might match on. It also makes the 404
body identical across machines, which is what lets the golden snapshots compare it.

### The 500 body

An unhandled error returns `{"statusCode":500,"message":"Internal server error"}` and nothing else.
The stack trace goes to the log, never to the response. A Prisma error that is not a not-found
error keeps its `code`, `error`, and `message` fields so that a unique-constraint violation is
still distinguishable.

### The not-found mapping

The shared repository base maps the ORM's not-found error to `NotFoundError` with the stable
sentence. Every slice goes through the same mapping, so every 404 looks the same.

## Consequences

- The four legacy shapes are reproduced exactly, including their inconsistent key order.
- A slice cannot invent an error shape, because it cannot render a response directly.
- The 404 body changes in content, though not in shape. The regression suite asserts the shape and
  the final sentence, and normalizes the rest.
- The 404 no longer tells a caller which line of source code failed. That was never a useful
  signal and it leaked the server's filesystem layout.
- One middleware owns the error contract. Changing it is a platform-slice change, not a
  per-slice change, which means it cannot drift between slices.

## Rejected alternatives

- **Use a single uniform error envelope.** Rejected: every client that parses the legacy 400 body
  reads `message` first and `error` second, and the 401 body has no `error` key at all. Uniformity
  is worth a version bump, not a framework migration.
- **Let handlers render their own errors.** Rejected: six slices land in parallel and would produce
  six slightly different error shapes within a day.
- **Keep the raw Prisma message in the 404.** Rejected: it leaks an absolute path and source code,
  and it makes golden snapshots machine-specific.
- **Return 404 with an empty body.** Rejected: it breaks clients that read `message`.

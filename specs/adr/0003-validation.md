# ADR 0003: Request validation

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: every slice

## Context

The legacy app looks like it validates requests. It does not.

The DTOs carry `class-validator` decorators, and `main.ts` installs a global `ValidationPipe`. But
the decorators are on the nested DTOs, and the envelope DTOs never declare them with
`@ValidateNested`. The pipe validates only the decorated properties of the root object, and the
root objects have none. The result: no request body is ever validated.

This was confirmed by running the legacy app. Registering with `{"user":{"username":"x","email":"not-an-email","password":"x"}}`
returns 200 and creates the user. Registering with an empty `username` returns 500, because the
column is unique and two users cannot both have the empty string as their name.

This is quirk Q13 in `specs/legacy/legacy-api-contract.json`, and it is the single most
consequential finding of the migration.

Two forces pull in opposite directions:

- The migration's primary rule is that the public contract does not change. Adding validation
  turns requests that used to return 200 into requests that return 400. That is a breaking change
  for any client that relied on the permissive behavior.
- Leaving the API permissive keeps an unauthenticated registration endpoint that accepts a
  one-character password and an email with no domain. That is a real security weakness, and a
  reviewer will keep raising it.

## Decision

### The migration preserves the acceptance behavior

The Express implementation accepts the same inputs the Nest implementation accepted. It does not
add a single new 400. A request that the legacy app accepted with 200, the Express app accepts
with 200. A request that the legacy app rejected with 400 for a domain reason, the Express app
rejects with 400 and the same message.

Concretely, the implementation:

- Validates the presence and type of the top-level envelope key (`user`, `article`, `comment`),
  because the legacy app crashes with 500 when it is missing, and a 500 is the legacy behavior for
  a body it cannot parse.
- Does not validate the contents of the envelope. Any string is accepted for `email`, `password`,
  `username`, `title`, `description`, and `body`.
- Does not default `tagList`. The legacy app throws `dto.tagList is not iterable` and returns 500
  when it is missing, so the Express app requires it the same way.

### The hardening is a separate, explicit proposal

Tightening the API is a real improvement and it belongs in the backlog, but it does not belong in
a framework migration. It is written up as a proposal:

```
specs/proposals/0001-request-validation.md
```

The proposal specifies the exact rules, the exact new 400 bodies, the affected routes, and the
client impact. It carries its own contract version bump and its own rollout plan, so it can be
approved, scheduled, and rolled back independently of the migration.

### The validator library

`zod` is used for the structural checks that do exist (envelope presence, type of the envelope
value). `zod` was chosen over `class-validator` because the legacy decorators gave a false
impression of working validation, and a schema-first library makes the accepted shape explicit at
the point of use. `zod` also produces a single error list that maps cleanly onto the legacy
validation error shape for the future hardening proposal.

### Unknown fields

Unknown fields are ignored, not rejected. The legacy app ignores them, and rejecting them would
be a new 400.

## Consequences

- The migration introduces no new rejection. Every legacy 200 stays a 200.
- The `zod` dependency is small and has no runtime dependency on a framework.
- The security reviewer will keep reporting permissive input handling. That is expected, and the
  correct response is to point at the proposal, not to change the code inside the migration.
- The one place where the implementation is stricter than the legacy app is the 500 for a missing
  envelope key. It must return exactly `{"statusCode":500,"message":"Internal server error"}`, not
  a validation error, because that is what the legacy app returned.
- When the hardening proposal is approved, the `zod` schemas become the single source of truth
  for the request shapes, which makes that change cheap.

## Rejected alternatives

- **Validate properly during the migration.** Rejected: it changes the contract. The whole point
  of this program is that the framework changes and the contract does not.
- **Keep `class-validator` for continuity.** Rejected: the decorators are what created the false
  impression of validation. Carrying them forward carries the confusion forward.
- **Reject unknown fields.** Rejected: that is a new 400.
- **Sanitize inputs silently, for example trimming usernames.** Rejected: it changes stored values
  and therefore changes responses.

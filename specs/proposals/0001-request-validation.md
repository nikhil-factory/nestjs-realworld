# Proposal 0001: enable request validation

Status: **proposed, not applied.** This change is deliberately *not* part of the migration.

Owner: the **owner of the repository**. A human decides. The migration slice does not apply it.

## Problem

The legacy NestJS app declares `class-validator` DTOs and a global
`ValidationPipe({ transform: true })`, but the validation never runs against the nested request
bodies. Registering with the email `not-an-email` and the password `x` succeeds with 200 and
creates a user. This is quirk `Q13`.

The cause is that the global pipe validates the top-level object, not the nested payload, and the
DTOs it validates do not constrain the fields that matter.

## Why the migration does not apply it

Enabling validation changes the public contract. A request that used to return 200 now returns 400.
Clients that rely on the permissive behavior break. The migration's job is to move the framework
without moving the contract, so this is a separate, later change with its own approval.

## Proposed behavior

| Route | Rule | Response when broken |
| --- | --- | --- |
| `POST /api/users` | `user.email` must match an email format | 400 |
| `POST /api/users` | `user.password` must be at least 8 characters | 400 |
| `POST /api/users` | `user.username` must be 1 to 30 characters | 400 |
| `POST /api/users/login` | `user.email` must match an email format | 400 |
| `POST /api/articles` | `article.title`, `article.description`, `article.body` must be non-empty strings | 400 |
| `POST /api/articles/:slug/comments` | `comment.body` must be a non-empty string | 400 |

The error body would be the one the app already uses for domain errors:
`400 { message, error: "Bad Request", statusCode: 400 }`.

## Options

1. **Do nothing.** Keep the permissive behavior forever. The app accepts junk accounts.
2. **Validate only on write, never on read.** A middle ground: create and update validate, reads
   do not. Still a breaking change for writers.
3. **Validate everywhere, as above.** The recommended option, once approved.

## Compatibility impact

Any client that registers with a non-email address or a short password starts getting a 400. This
is a visible break and needs a release note and a version bump.

## Rollout

1. Owner approves.
2. Land the validation behind a configuration flag, default off.
3. Run the suite with the flag on and record the exact set of requests that change status code.
4. Turn the flag on in a release, announce it, and remove the flag one release later.

## Test impact

The quirk test for `Q13` changes meaning. It becomes "validation is enabled" instead of "validation
never runs", and the legacy-permissive behavior moves to a separate test that asserts the flag-off
path.

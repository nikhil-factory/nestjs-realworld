# Proposal 0002: reject a malformed token on optional-auth routes

Status: **proposed, not applied.** This change is deliberately *not* part of the migration.

Owner: the **owner of the repository**. A human decides.

## Problem

Routes with optional authentication accept a malformed or expired token and silently treat the
request as anonymous. A request with `Authorization: Token garbage` to `GET /api/articles` returns
200 with the public view of the article, the same as a request with no header at all.

The route keeps working, but the caller is not told their token is bad. A client with a stale token
silently loses the personalized fields (`favorited`, `following`) with no signal that anything went
wrong.

## Why the migration does not apply it

The legacy app already behaves this way, so changing it would change the contract. The migration
reproduces it and records it in the contract as quirk `Q18`.

## Proposed behavior

On a route with optional authentication:

- No `Authorization` header: anonymous, as today.
- A well-formed `Token <jwt>` that verifies: authenticated, as today.
- A well-formed `Token <jwt>` that fails verification, or a header that is not `Token <jwt>`:
  **401** instead of anonymous.

The 401 body is the one already in use: `{ message: "Unauthorized", statusCode: 401 }`.

## Options

1. **Do nothing.** Keep the silent downgrade.
2. **401 on an invalid token.** The recommended option, once approved.
3. **Log a warning and stay anonymous.** No contract change, but the client still gets no signal.

## Compatibility impact

A client that sends a stale token on an optional-auth route starts getting 401 where it used to get
200. That is the point, but it is still a break, and it needs a release note.

## Rollout

1. Owner approves.
2. Land behind a configuration flag, default off.
3. Measure how many requests are affected in the first week.
4. Turn the flag on in a release and announce it.

## Test impact

The auth matrix gains a case: an optional-auth route with a malformed token returns 401. The
existing quirk test for the permissive behavior becomes the flag-off path.

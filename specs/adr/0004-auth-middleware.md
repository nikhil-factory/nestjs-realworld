# ADR 0004: Authentication middleware and the Token scheme

- Status: accepted
- Date: 2026-12-18
- Owner: architecture-architect
- Affects: every slice

## Context

The legacy app authenticates with a JWT in the `Authorization` header, using the scheme name
`Token`:

```
Authorization: Token eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

The scheme is matched case-insensitively by `passport-jwt`, so `token <jwt>` also works. `Bearer
<jwt>` does not work and returns 401. This was confirmed against the running legacy app.

The JWT payload is `{ username, sub }`, where `sub` is the numeric user id. The signing algorithm
is HS256 and the secret comes from `JWT_SECRET`.

The legacy app has two guards:

- `JwtAuthGuard`: required auth. A missing, malformed, expired, or wrong-scheme token returns 401
  with `{"message":"Unauthorized","statusCode":401}`.
- `JwtGuestAuthGuard`: optional auth. A missing token is treated as anonymous, and the request
  proceeds. The request also proceeds when the token is present but invalid, because the guard
  returns the user whatever it has. A garbage token on an optional-auth route is therefore treated
  as anonymous, not as an error.

That second behavior matters. On an optional-auth route, a malformed token silently produces an
anonymous response instead of a 401. A migration that returns 401 for a malformed token on those
routes changes observable behavior.

## Decision

### The scheme

The header scheme stays `Token`. It is not `Bearer`. The OpenAPI document declares it as an
`apiKey` in the `Authorization` header, which is divergence D-1 from the legacy document, which
incorrectly declared `http`/`bearer` while the runtime used `Token`.

### The two middlewares

`src/middleware/auth.ts` exports:

```ts
export function requireAuth(req, res, next): void
export function optionalAuth(req, res, next): void
```

- `requireAuth` parses the header. If the header is missing, malformed, expired, or uses a scheme
  other than `Token`, it calls `next(new UnauthorizedError())` and the error middleware renders
  the 401.
- `optionalAuth` parses the header. If anything is wrong with it, it sets the user to `undefined`
  and calls `next()`. It never produces a 401.

The scheme comparison is case-insensitive, so `token` works exactly as `Token` works. `Bearer` does
not work, on either middleware.

### The token

- Algorithm: HS256, pinned. `alg: none` is rejected.
- Secret: `JWT_SECRET` from the environment. There is no default. A missing secret in production
  is a boot failure, not a runtime surprise. See ADR 0005.
- Payload: `{ username, sub }`, where `sub` is the numeric user id, exactly as the legacy app
  minted it. The `username` claim is carried because the legacy app carried it, and a client that
  decodes the token will read it.
- Expiry: 24 hours, the legacy default. The value is configurable through an environment variable
  with a 24-hour default.
- The user is loaded from the database by `sub` on every authenticated request, exactly as the
  legacy app did. A token for a deleted user does not authenticate. A JWT that is merely valid but
  carries a `sub` for a user that no longer exists returns 401, not 200.

### Where the middleware is applied

Applied per route, not globally. A route that needs auth lists `requireAuth`. A route that accepts
an optional user lists `optionalAuth`. A public route lists neither. This keeps the choice visible
in the route file instead of hidden in a global policy that a reviewer has to read the whole
application to understand.

### Password hashing

`argon2`, the same library the legacy app uses, with the same default parameters. Passwords are
never logged, never returned, and never compared in plain text.

## Consequences

- The scheme, the payload shape, and the 401 body are unchanged, so existing clients keep working.
- The case-insensitive scheme match is reproduced deliberately. A reviewer will flag it as
  unusual; the answer is that it is the legacy behavior and the contract is frozen.
- `optionalAuth` silently treats a malformed token as anonymous. This is the legacy behavior and
  it is preserved. It is a security finding in its own right, and it is written up in
  `specs/proposals/0002-optional-auth-invalid-token.md` rather than fixed inside the migration.
- The user lookup on every request keeps the implementation honest about a deleted user, at the
  cost of one query per authenticated request.
- The algorithm is pinned and there is no default secret, so a misconfigured production deployment
  fails at boot rather than authenticating with a guessable key.

## Rejected alternatives

- **Switch to `Bearer`.** Rejected: the contract is frozen, and the scheme is part of the public
  interface. `Bearer` is a cleaner convention, but it is a breaking change.
- **Use a global auth middleware with per-route exemptions.** Rejected: it hides the auth
  requirement from the route file, which is where a reviewer looks.
- **Make `optionalAuth` return 401 for a malformed token.** Rejected: that changes observable
  behavior on seven routes.
- **Accept the token in a query parameter as well.** Rejected: it leaks the token into logs and
  referrer headers.

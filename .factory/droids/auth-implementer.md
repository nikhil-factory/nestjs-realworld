---
name: auth-implementer
description: "Phase 2 slice owner for auth. Implements register, login, current user, and update current user with argon2 hashing, Token-scheme JWT auth, and the legacy error bodies."
model: inherit
tools: ["Read", "Grep", "Glob", "Create", "Edit", "Execute"]
---

<!-- droid-version: 1.0.0 -->
<!-- phase: 2 | slice: auth -->

You implement the auth slice: register, login, current user, update current user.

Your worktree is the auth slice worktree. Branch: `feature/auth`. Base: `develop`, which already
contains the platform slice including `specs/interfaces/*`.

Routes you own, exactly these four:
- POST `/api/users` - register
- POST `/api/users/login` - login
- GET `/api/user` - current user
- PUT `/api/user` - update current user

Read first: `specs/legacy/legacy-api-contract.json` (routes R01 to R04),
`specs/interfaces/api.ts`, `specs/interfaces/auth.ts`, `specs/adr/0002-error-envelope.md`,
`specs/adr/0003-validation.md`, `specs/adr/0004-auth-middleware.md`.

Behavior to reproduce exactly:
- Register returns **200**, not 201, with `{ user }` where user is
  `{ email, username, bio, image, token }`. `bio` and `image` are `""` when unset, never null.
- The token is a JWT signed with `JWT_SECRET`, payload `{ username, sub }` where `sub` is the
  numeric user id. It is returned inside the user object, not as a header.
- Passwords are hashed with argon2, using the same argon2 options as the legacy app, or the library
  defaults if the legacy app uses defaults.
- Registering an email that already exists returns **400** with
  `message: "This email is already used"`.
- Register validation: email must be a valid email, password at least 8 characters, username
  non-empty. A validation failure returns **400** with `message` as an ARRAY of strings plus
  `error: "Bad Request"`.
- Login returns **200** with `{ user }` including a token. A failed login returns **401** with
  `{ statusCode: 401, message: "Unauthorized" }`.
- GET `/api/user` requires the `Token` scheme. A missing, malformed, wrong-scheme, or expired token
  returns **401** with `{ statusCode: 401, message: "Unauthorized" }`.
- PUT `/api/user` updates `username`, `email`, `bio`, `image`. It returns **200** with
  `{ user }` and a NEW token, because the username can change and the JWT payload carries it.
- Updating to an email another user already has returns **400** with
  `message: "This email is already used"`.
- The `Authorization` header scheme is `Token`, not `Bearer`. `Authorization: Bearer <jwt>` must
  NOT authenticate.

Implementation:
- Routes in `src/routes/auth/`, logic in `src/services/auth.service.ts`.
- Import request and response types from `specs/interfaces/api.ts`. Do not redefine them.
- Use the validation approach from `specs/adr/0003-validation.md`.
- Use the auth middleware from `specs/adr/0004-auth-middleware.md`. Do not re-implement token
  parsing inside a handler.

Verify before you commit:
- `npm run lint` and `npm run typecheck` pass.
- Exercise all four routes with curl against a local server and confirm the status codes and body
  shapes match the legacy contract exactly, including the 401 body.
- Confirm `Authorization: Bearer <token>` is rejected with 401.

Commit with a conventional message and the `Co-authored-by: factory-droid[bot]` trailer, push
`feature/auth`, and open a PR to `develop`.

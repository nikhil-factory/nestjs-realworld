# The Conduit API Contract

The prose companion to `specs/api/realworld-express.openapi.yaml`. The machine-checkable source of
truth for what the API does is `specs/legacy/legacy-api-contract.json`.

## Base path and documentation

| | |
| --- | --- |
| Base path | `/api` |
| Swagger UI | `/api` |
| OpenAPI document | `/api-json` |
| Content type | `application/json` |
| CORS | enabled, `Access-Control-Allow-Origin: *` |

## Authentication

```
Authorization: Token <jwt>
```

- The scheme is `Token`. Not `Bearer`.
- The scheme match is **case-insensitive**. `token <jwt>` authenticates exactly as `Token <jwt>`
  does. This is the legacy behavior and it is preserved.
- `Bearer <jwt>` is rejected with 401 on every route.
- The JWT is HS256, signed with `JWT_SECRET`. The payload is `{ username, sub }`, where `sub` is
  the numeric user id. The token also carries `iat` and `exp`, with a 24-hour lifetime.
- The user is loaded from the database on every authenticated request. A token for a deleted user
  does not authenticate.
- A password is hashed with argon2 and is never returned, logged, or compared in plain text.

### The two auth levels

| Level | Missing token | Malformed token | Expired token |
| --- | --- | --- | --- |
| Required | 401 | 401 | 401 |
| Optional | anonymous | anonymous | anonymous |

Optional auth treats a malformed token as anonymous rather than as an error. This is the legacy
behavior, confirmed against the running app. See `specs/adr/0004-auth-middleware.md`.

### Which routes require what

| Auth | Routes |
| --- | --- |
| None | `POST /api/users`, `POST /api/users/login`, `GET /api/tags` |
| Optional | `GET /api/articles`, `GET /api/articles/{slug}`, `GET /api/articles/{slug}/comments`, `GET /api/profiles/{username}` |
| Required | everything else |

## Error envelopes

The shapes are not uniform, and they are reproduced exactly. Key order matters, because the golden
JSON snapshots compare the serialized bytes.

### 400, domain rejection

```json
{ "message": "This email is already used", "error": "Bad Request", "statusCode": 400 }
```

Key order: `message`, `error`, `statusCode`.

### 401, unauthenticated

```json
{ "message": "Unauthorized", "statusCode": 401 }
```

Key order: `message`, `statusCode`. There is no `error` key.

### 404, missing record

```json
{ "statusCode": 404, "message": "An operation failed because it depends on one or more records that were required but not found. No record was found for a query." }
```

Key order: `statusCode`, `message`. See divergence D-4 for the message text.

### 500, unhandled error

```json
{ "statusCode": 500, "message": "Internal server error" }
```

Key order: `statusCode`, `message`. The stack trace goes to the log, never to the response.

### 500, Prisma error that escaped the filter

```json
{ "statusCode": 500, "code": "P2002", "error": "Internal Server Error", "message": "..." }
```

Key order: `statusCode`, `code`, `error`, `message`. This is what a unique constraint violation
returns.

## The domain error messages

Every message is exact. The regression suite compares them byte for byte.

| Message | Status | Routes |
| --- | --- | --- |
| `This email is already used` | 400 | `POST /api/users`, `PUT /api/user` |
| `Article with same title already exist` | 400 | `POST /api/articles` |
| `You cannot edit article from other authors` | 400 | `PUT /api/articles/{slug}`, `DELETE /api/articles/{slug}` |
| `Cannot follow yourself` | 400 | `POST /api/profiles/{username}/follow` |
| `Comment not found` | 400 | `DELETE /api/articles/{slug}/comments/{commentId}` |
| `You cannot delete comment of different user` | 400 | `DELETE /api/articles/{slug}/comments/{commentId}` |

## Pagination and filtering

`GET /api/articles` and `GET /api/articles/feed`:

| Parameter | Default | Range | Notes |
| --- | --- | --- | --- |
| `limit` | 20 | 0 to 20 | Clamped to a maximum of 20. `limit=100` returns 20 articles. `limit=0` returns 0 articles. |
| `offset` | 0 | 0 and up | Skips articles. An offset past the end returns 0 articles. |
| `author` | none | substring | Matches a substring of the username. |
| `favorited` | none | substring | Matches a substring of the username of a user who favorited the article. |
| `tag` | none | exact | Matches the tag name exactly. |

`articlesCount` is the **total** number of articles matching the filters, not the size of the page.
With 27 matching articles and `limit=5`, the response carries `articlesCount: 27` and 5 articles.

### Ordering

| Collection | Order |
| --- | --- |
| Articles | id descending, so newest first |
| Comments | id descending, so newest first |
| Tags | name ascending |

## Response shapes

### User

```json
{ "username": "alice", "email": "alice@example.com", "bio": "", "image": "", "token": "eyJ..." }
```

Key order: `username`, `email`, `bio`, `image`, `token`. `bio` and `image` are **empty strings**
when unset.

### Profile

```json
{ "username": "alice", "bio": null, "image": null, "following": false }
```

Key order: `username`, `bio`, `image`, `following`. `bio` and `image` are **null** when unset.

The same column produces two different JSON representations depending on which DTO renders it. That
is the legacy behavior and it is preserved.

### Article

```json
{
  "tagList": ["alpha", "zeta"],
  "title": "Alpha",
  "slug": "alpha",
  "description": "d",
  "body": "b",
  "author": { "username": "alice", "bio": null, "image": null, "following": false },
  "favorited": false,
  "favoritesCount": 0,
  "createdAt": "2026-01-01T00:00:00.000Z",
  "updatedAt": "2026-01-01T00:00:00.000Z"
}
```

Key order: `tagList`, `title`, `slug`, `description`, `body`, `author`, `favorited`,
`favoritesCount`, `createdAt`, `updatedAt`.

`tagList` is sorted **alphabetically**, not in creation order.

### Comment

```json
{
  "id": 1,
  "body": "Nice article",
  "author": { "username": "alice", "bio": null, "image": null, "following": false },
  "createdAt": "2026-01-01T00:00:00.000Z",
  "updatedAt": "2026-01-01T00:00:00.000Z"
}
```

Key order: `id`, `body`, `author`, `createdAt`, `updatedAt`.

### Delete responses

`DELETE /api/articles/{slug}` and `DELETE /api/articles/{slug}/comments/{commentId}` both return
**200** with the body:

```json
{}
```

There is no `article` key and no `comment` key. This is the legacy behavior and it is preserved.

### Idempotency

| Operation | Repeated call |
| --- | --- |
| Favorite an already-favorited article | 200, the article unchanged |
| Unfavorite a non-favorited article | 200, the article unchanged |
| Follow an already-followed user | 200, the profile unchanged |
| Unfollow a not-followed user | 200, the profile unchanged |

## Request bodies

The runtime does **not** validate request bodies. See ADR 0003 and divergence D-2.

| Route | Body | Required in practice |
| --- | --- | --- |
| `POST /api/users` | `{ user: { username, email, password } }` | `user` |
| `POST /api/users/login` | `{ user: { email, password } }` | `user` |
| `PUT /api/user` | `{ user: { username?, email?, bio?, image? } }` | `user` |
| `POST /api/articles` | `{ article: { title, description, body, tagList } }` | `article` and `tagList` |
| `PUT /api/articles/{slug}` | `{ article: { title?, description?, body? } }` | `article` |
| `POST /api/articles/{slug}/comments` | `{ comment: { body } }` | `comment` |

A request missing its top-level key returns **500** with
`{"statusCode":500,"message":"Internal server error"}`. That is the legacy behavior.

`tagList` is required when creating an article, even though the legacy DTO declared a default of
`[]`. The default never applied, because the nested DTO was never instantiated.

## Route to legacy source

| # | Method | Path | Legacy source |
| --- | --- | --- | --- |
| R01 | POST | `/api/users` | `src/users/users.controller.ts`, `src/users/users.service.ts` |
| R02 | POST | `/api/users/login` | `src/users/users.controller.ts`, `src/auth/auth.service.ts` |
| R03 | GET | `/api/user` | `src/user/user.controller.ts` |
| R04 | PUT | `/api/user` | `src/user/user.controller.ts`, `src/user/user.service.ts` |
| R05 | GET | `/api/articles` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R06 | GET | `/api/articles/feed` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R07 | GET | `/api/articles/{slug}` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R08 | POST | `/api/articles` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R09 | PUT | `/api/articles/{slug}` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R10 | DELETE | `/api/articles/{slug}` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R11 | POST | `/api/articles/{slug}/favorite` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R12 | DELETE | `/api/articles/{slug}/favorite` | `src/articles/articles.controller.ts`, `src/articles/articles.service.ts` |
| R13 | GET | `/api/articles/{slug}/comments` | `src/articles/comments/comments.controller.ts` |
| R14 | POST | `/api/articles/{slug}/comments` | `src/articles/comments/comments.controller.ts` |
| R15 | DELETE | `/api/articles/{slug}/comments/{commentId}` | `src/articles/comments/comments.controller.ts` |
| R16 | GET | `/api/profiles/{username}` | `src/profiles/profiles.controller.ts` |
| R17 | POST | `/api/profiles/{username}/follow` | `src/profiles/profiles.controller.ts` |
| R18 | DELETE | `/api/profiles/{username}/follow` | `src/profiles/profiles.controller.ts` |
| R19 | GET | `/api/tags` | `src/tags/tags.controller.ts` |

## Divergences

These are the only intentional differences between the legacy API and the target API. Every one is
recorded so the reviewer does not have to rediscover it.

### D-1: the OpenAPI document now declares the real auth scheme

The legacy served document declared `http`/`bearer`, because `main.ts` called `addBearerAuth()`.
The runtime always used the `Token` scheme. The target document declares `apiKey` in the
`Authorization` header with scheme `Token`.

**Behavior change: none. Documentation change: yes. Owner decision: not needed.**

### D-2: request bodies stay permissive

The legacy app never validated a request body. The target app does not either, so that the
migration introduces no new 400 responses. Tightening the API is written up as a separate proposal
in `specs/proposals/0001-request-validation.md`.

**Behavior change: none. Security impact: real, and tracked separately. Owner decision: not
needed for the migration; needed for the hardening proposal.**

### D-3: the OpenAPI document version moves from 3.0.0 to 3.1.0

**Behavior change: none. Documentation change: yes. Owner decision: not needed.**

### D-4: the 404 message no longer leaks the filesystem path and source snippet

The legacy 404 body was the raw Prisma error text:

```
Invalid `this.prisma.article.findUniqueOrThrow()` invocation in
/absolute/path/to/articles.service.ts:75:47

  72 }
  73
  74 async get(slug: string, currentUser: User | null = null) {
→ 75   const article = await this.prisma.article.findUniqueOrThrow(
An operation failed because it depends on one or more records that were required but not found. No record was found for a query.
```

The target keeps the JSON shape, the status code, and the final sentence, and drops the path and
the snippet. This removes an information disclosure and makes the body identical across machines, so
the golden snapshots can compare it.

**Behavior change: yes, in the message text only. Owner decision: needed, and it is a security
improvement that is very unlikely to break a client.**

### D-5: the `author` and `favorited` filters become case-sensitive

SQLite's `LIKE` is case-insensitive for ASCII. Postgres's is case-sensitive. The filters are a
substring match on a username, and usernames are case-sensitive identifiers, so the target accepts
case-sensitive matching and treats the legacy behavior as an accident of the storage engine.

**Behavior change: yes. Owner decision: NEEDED. A client that searches by `ALICE` and expects to
find `alice` will stop working. The fix, if the owner wants case-insensitive matching, is localized
to two predicates in `src/repositories/article.repository.ts`.**

## Owner decisions required

| Id | Decision | Blocking |
| --- | --- | --- |
| D-5 | Case-sensitive or case-insensitive `author` and `favorited` filters | Release, not development |
| D-4 | Accept the 404 message change | Release, not development |
| Actions | Enable GitHub Actions on the repository | Every CI gate |

## Operational endpoints

These are new and sit outside the `/api` prefix, so no legacy route is affected.

| Endpoint | Purpose |
| --- | --- |
| `GET /health/live` | Liveness. No dependencies. Always 200 while the process is up. |
| `GET /health/ready` | Readiness. 200 when the database is reachable, 503 when it is not. |

They are not part of the RealWorld contract and are not in the OpenAPI baseline. They are excluded
from the parity table on purpose.

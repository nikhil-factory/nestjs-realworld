# API Parity Table

Generated from `specs/legacy/legacy-api-contract.json` by
`.factory/scripts/generate-contract-docs.py`. Do not edit by hand.

This table is the proof that the NestJS to Express migration did not change the
public contract. Each route lists the legacy implementation it was migrated from
and the target route it became.

| # | Method | Path | Legacy source | Target | Auth | Success |
| --- | --- | --- | --- | --- | --- | --- |
| R01 | POST | `/api/users` | `src/users/users.controller.ts:30, src/users/users.service.ts` | `POST /api/users` | none | 200 |
| R02 | POST | `/api/users/login` | `src/users/users.controller.ts:50, src/auth/auth.service.ts` | `POST /api/users/login` | none | 200 |
| R03 | GET | `/api/user` | `src/user/user.controller.ts:30` | `GET /api/user` | required | 200 |
| R04 | PUT | `/api/user` | `src/user/user.controller.ts:43, src/user/user.service.ts` | `PUT /api/user` | required | 200 |
| R05 | GET | `/api/articles` | `src/articles/articles.controller.ts:46, src/articles/articles.service.ts` | `GET /api/articles` | optional | 200 |
| R06 | GET | `/api/articles/feed` | `src/articles/articles.controller.ts:65, src/articles/articles.service.ts` | `GET /api/articles/feed` | required | 200 |
| R07 | GET | `/api/articles/{slug}` | `src/articles/articles.controller.ts:82, src/articles/articles.service.ts` | `GET /api/articles/{slug}` | optional | 200 |
| R08 | POST | `/api/articles` | `src/articles/articles.controller.ts:100, src/articles/articles.service.ts` | `POST /api/articles` | required | 200 |
| R09 | PUT | `/api/articles/{slug}` | `src/articles/articles.controller.ts:121, src/articles/articles.service.ts` | `PUT /api/articles/{slug}` | required | 200 |
| R10 | DELETE | `/api/articles/{slug}` | `src/articles/articles.controller.ts:150, src/articles/articles.service.ts` | `DELETE /api/articles/{slug}` | required | 200 |
| R11 | POST | `/api/articles/{slug}/favorite` | `src/articles/articles.controller.ts:164, src/articles/articles.service.ts` | `POST /api/articles/{slug}/favorite` | required | 200 |
| R12 | DELETE | `/api/articles/{slug}/favorite` | `src/articles/articles.controller.ts:188, src/articles/articles.service.ts` | `DELETE /api/articles/{slug}/favorite` | required | 200 |
| R13 | GET | `/api/articles/{slug}/comments` | `src/articles/comments/comments.controller.ts:41, src/articles/comments/comments.service.ts` | `GET /api/articles/{slug}/comments` | optional | 200 |
| R14 | POST | `/api/articles/{slug}/comments` | `src/articles/comments/comments.controller.ts:61, src/articles/comments/comments.service.ts` | `POST /api/articles/{slug}/comments` | required | 200 |
| R15 | DELETE | `/api/articles/{slug}/comments/{commentId}` | `src/articles/comments/comments.controller.ts:93, src/articles/comments/comments.service.ts` | `DELETE /api/articles/{slug}/comments/{commentId}` | required | 200 |
| R16 | GET | `/api/profiles/{username}` | `src/profiles/profiles.controller.ts:34, src/profiles/profiles.service.ts` | `GET /api/profiles/{username}` | optional | 200 |
| R17 | POST | `/api/profiles/{username}/follow` | `src/profiles/profiles.controller.ts:54, src/profiles/profiles.service.ts` | `POST /api/profiles/{username}/follow` | required | 200 |
| R18 | DELETE | `/api/profiles/{username}/follow` | `src/profiles/profiles.controller.ts:77, src/profiles/profiles.service.ts` | `DELETE /api/profiles/{username}/follow` | required | 200 |
| R19 | GET | `/api/tags` | `src/tags/tags.controller.ts:16, src/tags/tags.service.ts` | `GET /api/tags` | none | 200 |

## Quirks

| Id | Severity | Routes | Behavior |
| --- | --- | --- | --- |
| Q01 | contract-breaking | R10 | DELETE /api/articles/{slug} returns 200 with the body {}. The response has no 'article' key at all. |
| Q02 | contract-breaking | R15 | DELETE /api/articles/{slug}/comments/{commentId} returns 200 with the body {}. There is no 'comment' key. |
| Q03 | contract-breaking | R08,R11,R14,R17,R01,R02 | Every create route returns 200, not 201. |
| Q04 | contract-breaking | R10,R12,R15,R18 | Every delete route returns 200, not 204. |
| Q05 | contract-breaking | R03,R04,R16 | User.bio and User.image are empty strings when unset. Profile.bio and Profile.image are null when unset. The same underlying column produces two different JSON representations. |
| Q06 | contract-breaking | R05,R07,R08,R09,R11,R12 | Article.tagList is sorted alphabetically. Input ["zeta","alpha"] is returned as ["alpha","zeta"]. |
| Q07 | contract-breaking | R05,R07,R08,R09,R11,R12 | The article JSON key order is tagList, title, slug, description, body, author, favorited, favoritesCount, createdAt, updatedAt. tagList comes first. |
| Q08 | contract-breaking | R01,R02,R03,R04 | The user JSON key order is username, email, bio, image, token. The class declares email first. |
| Q09 | contract-breaking | R05,R06 | limit defaults to 20 and is clamped to a maximum of 20. limit=100 returns 20 articles. limit=0 returns 0 articles. |
| Q10 | contract-breaking | R05,R06 | articlesCount is the total number of articles matching the filters, not the number returned in this page. With 27 articles and limit=5 the response carries articlesCount 27 and 5 articles. |
| Q11 | contract-breaking | R05 | The author and favorited query filters match on a SUBSTRING of the username. The tag filter is an EXACT match. |
| Q12 | contract-breaking | R05,R13,R19 | Articles and comments are ordered by id descending. Tags are ordered by name ascending. |
| Q13 | contract-breaking | R01,R02,R04,R08,R09,R14 | REQUEST VALIDATION NEVER RUNS. Registering with email 'not-an-email' and password 'x' succeeds with 200. The class-validator decorators on the nested DTOs are never evaluated. |
| Q14 | contract-breaking | R01,R02,R08,R14 | A request missing its required top-level key returns 500 with the body {"statusCode":500,"message":"Internal server error"}. This includes an empty body and a body of {}. |
| Q15 | contract-breaking | R08 | Creating an article without tagList returns 500. The article payload is {article:{title,description,body,tagList}} and tagList is mandatory in practice even though the DTO declares a default of []. |
| Q16 | contract-breaking | R01 | A unique constraint violation returns 500 with the body {"statusCode":500,"code":"P2002","error":"Internal Server Error","message":"<Prisma text>"}. |
| Q17 | information-disclosure | R07,R13,R16 | The 404 body leaks the raw Prisma error, which contains an ABSOLUTE FILESYSTEM PATH and a SOURCE-CODE SNIPPET with line numbers. |
| Q18 | contract-breaking | R03,R04,R05,R06,R07,R08,R09,R10,R11,R12,R13,R14,R15,R16,R17,R18 | The auth scheme match is CASE-INSENSITIVE. 'Authorization: token <jwt>' authenticates. 'Authorization: Bearer <jwt>' does not. |
| Q19 | contract-breaking | R11,R12,R17,R18 | Favoriting an already-favorited article, unfavoriting a non-favorited one, following an already-followed user, and unfollowing a not-followed user all return 200 with the unchanged state. |
| Q20 | testability | R07,R13,R16 | The 404 message text is machine-specific because it contains an absolute path and a source snippet. It cannot be compared byte-for-byte across machines. |
| Q21 | contract-breaking | R04 | PUT /api/user returns a NEW token. After a username change the token payload carries the new username. |
| Q22 | contract-breaking | R02 | Logging in with an unknown email returns 401, identical to a wrong password. The response does not distinguish the two. |


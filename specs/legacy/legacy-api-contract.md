# Legacy API Contract

Generated from `specs/legacy/legacy-api-contract.json` by
`.factory/scripts/generate-contract-docs.py`. Do not edit by hand.

Status: **verified**. Verified against commit `2ae16c5`.

The legacy app was booted on SQLite (DATABASE_URL=file:./prisma/dev.db) and every route was exercised with curl. The observed status codes, key sets, key order, and error bodies in this document are what the running app returned.

## Totals

| Metric | Value |
| --- | --- |
| Routes | 19 |
| Distinct paths | 12 |
| Base path | `/api` |
| Swagger UI | `/api` |
| OpenAPI JSON | `/api-json` |

## Route table

| # | Method | Path | Auth | Success | Response | Quirks |
| --- | --- | --- | --- | --- | --- | --- |
| R01 | POST | `/api/users` | none | 200 | `UserResponse` | Q13, Q14, Q16 |
| R02 | POST | `/api/users/login` | none | 200 | `UserResponse` | Q13, Q14, Q22 |
| R03 | GET | `/api/user` | required | 200 | `UserResponse` | Q18 |
| R04 | PUT | `/api/user` | required | 200 | `UserResponse` | Q13, Q21 |
| R05 | GET | `/api/articles` | optional | 200 | `MultipleArticlesResponse` | Q09, Q10, Q11, Q12 |
| R06 | GET | `/api/articles/feed` | required | 200 | `MultipleArticlesResponse` | Q09, Q10, Q12 |
| R07 | GET | `/api/articles/{slug}` | optional | 200 | `SingleArticleResponse` | Q17, Q20 |
| R08 | POST | `/api/articles` | required | 200 | `SingleArticleResponse` | Q03, Q13, Q15 |
| R09 | PUT | `/api/articles/{slug}` | required | 200 | `SingleArticleResponse` | Q13 |
| R10 | DELETE | `/api/articles/{slug}` | required | 200 | `EmptyObject` | Q01, Q04 |
| R11 | POST | `/api/articles/{slug}/favorite` | required | 200 | `SingleArticleResponse` | Q03, Q19 |
| R12 | DELETE | `/api/articles/{slug}/favorite` | required | 200 | `SingleArticleResponse` | Q19 |
| R13 | GET | `/api/articles/{slug}/comments` | optional | 200 | `MultipleCommentsResponse` | Q12, Q17, Q20 |
| R14 | POST | `/api/articles/{slug}/comments` | required | 200 | `SingleCommentResponse` | Q03, Q13 |
| R15 | DELETE | `/api/articles/{slug}/comments/{commentId}` | required | 200 | `EmptyObject` | Q02, Q04 |
| R16 | GET | `/api/profiles/{username}` | optional | 200 | `ProfileResponse` | Q05, Q17, Q20 |
| R17 | POST | `/api/profiles/{username}/follow` | required | 200 | `ProfileResponse` | Q03, Q19 |
| R18 | DELETE | `/api/profiles/{username}/follow` | required | 200 | `ProfileResponse` | Q19 |
| R19 | GET | `/api/tags` | none | 200 | `TagsResponse` | Q12 |

## Authentication

- Scheme: `Token` in the `Authorization` header. Example: `Authorization: Token <jwt>`.
- The scheme match is case-insensitive.
- JWT: `HS256`, secret from `JWT_SECRET`, payload `{"username": "string", "sub": "number"}`.

### Documented scheme divergence

The legacy OpenAPI document declared http/bearer because main.ts called addBearerAuth(). The runtime never used Bearer. The target contract corrects the document to match the runtime. This is the only intentional divergence between the legacy served document and the target document, and it changes documentation, not behavior.

## Schemas

### `User`

| Key | Type | Required |
| --- | --- | --- |
| `username` | string | yes |
| `email` | string | yes |
| `bio` | string | yes |
| `image` | string | yes |

Key order on the wire: `username, email, bio, image`.

### `UserWithToken`

| Key | Type | Required |
| --- | --- | --- |
| `username` | string | yes |
| `email` | string | yes |
| `bio` | string | yes |
| `image` | string | yes |
| `token` | string | yes |

Key order on the wire: `username, email, bio, image, token`.

- bio and image are empty strings when unset, never null.
- The key order is username, email, bio, image, token. The class declares email first, but the properties are created on first assignment, so username is first on the wire.

### `UserResponse`

| Key | Type | Required |
| --- | --- | --- |
| `user` | #/schemas/UserWithToken | yes |

Key order on the wire: `user`.

### `Profile`

| Key | Type | Required |
| --- | --- | --- |
| `username` | string | yes |
| `bio` | string \| null | yes |
| `image` | string \| null | yes |
| `following` | boolean | yes |

Key order on the wire: `username, bio, image, following`.

- bio and image are null when unset. This differs from User, which uses empty strings.

### `ProfileResponse`

| Key | Type | Required |
| --- | --- | --- |
| `profile` | #/schemas/Profile | yes |

Key order on the wire: `profile`.

### `Article`

| Key | Type | Required |
| --- | --- | --- |
| `tagList` | array | yes |
| `title` | string | yes |
| `slug` | string | yes |
| `description` | string | yes |
| `body` | string | yes |
| `author` | #/schemas/Profile | yes |
| `favorited` | boolean | yes |
| `favoritesCount` | integer | yes |
| `createdAt` | string | yes |
| `updatedAt` | string | yes |

Key order on the wire: `tagList, title, slug, description, body, author, favorited, favoritesCount, createdAt, updatedAt`.

- tagList is first on the wire because it is the only property with a class initializer.
- tagList is sorted alphabetically, not in creation order.

### `SingleArticleResponse`

| Key | Type | Required |
| --- | --- | --- |
| `article` | #/schemas/Article | yes |

Key order on the wire: `article`.

### `MultipleArticlesResponse`

| Key | Type | Required |
| --- | --- | --- |
| `articles` | array | yes |
| `articlesCount` | integer | yes |

Key order on the wire: `articles, articlesCount`.

- articlesCount is the total number of matching articles, not the size of this page.

### `Comment`

| Key | Type | Required |
| --- | --- | --- |
| `id` | integer | yes |
| `body` | string | yes |
| `author` | #/schemas/Profile | yes |
| `createdAt` | string | yes |
| `updatedAt` | string | yes |

Key order on the wire: `id, body, author, createdAt, updatedAt`.

### `SingleCommentResponse`

| Key | Type | Required |
| --- | --- | --- |
| `comment` | #/schemas/Comment | yes |

Key order on the wire: `comment`.

### `MultipleCommentsResponse`

| Key | Type | Required |
| --- | --- | --- |
| `comments` | array | yes |

Key order on the wire: `comments`.

### `TagsResponse`

| Key | Type | Required |
| --- | --- | --- |
| `tags` | array | yes |

Key order on the wire: `tags`.

### `Error400Domain`

| Key | Type | Required |
| --- | --- | --- |
| `message` | string | yes |
| `error` | string | yes |
| `statusCode` | integer | yes |

Key order on the wire: `message, error, statusCode`.

- error is always the literal string 'Bad Request'.

### `Error401`

| Key | Type | Required |
| --- | --- | --- |
| `message` | string | yes |
| `statusCode` | integer | yes |

Key order on the wire: `message, statusCode`.

- message is always the literal string 'Unauthorized'. There is no 'error' key.

### `Error404`

| Key | Type | Required |
| --- | --- | --- |
| `statusCode` | integer | yes |
| `message` | string | yes |

Key order on the wire: `statusCode, message`.

- The message is the raw Prisma P2025 error text.
- It contains an absolute filesystem path and a source-code snippet, so it is machine-specific and must be normalized before any golden comparison.

### `Error500Generic`

| Key | Type | Required |
| --- | --- | --- |
| `statusCode` | integer | yes |
| `message` | string | yes |

Key order on the wire: `statusCode, message`.

- message is the literal string 'Internal server error' for an unhandled TypeError.

### `Error500Prisma`

| Key | Type | Required |
| --- | --- | --- |
| `statusCode` | integer | yes |
| `code` | string | yes |
| `error` | string | yes |
| `message` | string | yes |

Key order on the wire: `statusCode, code, error, message`.

- Returned when a Prisma known request error other than P2025 escapes the not-found filter, for example a unique constraint violation with code P2002.
- error is the literal string 'Internal Server Error'.

## Request bodies

### `NewUserRequest`

```json
{
  "type": "object",
  "properties": {
    "user": {
      "type": "object",
      "properties": {
        "username": {
          "type": "string"
        },
        "email": {
          "type": "string"
        },
        "password": {
          "type": "string"
        }
      },
      "required": [
        "username",
        "email",
        "password"
      ]
    }
  },
  "required": [
    "user"
  ]
}
```

### `LoginUserRequest`

```json
{
  "type": "object",
  "properties": {
    "user": {
      "type": "object",
      "properties": {
        "email": {
          "type": "string"
        },
        "password": {
          "type": "string"
        }
      },
      "required": [
        "email",
        "password"
      ]
    }
  },
  "required": [
    "user"
  ]
}
```

### `UpdateUserRequest`

```json
{
  "type": "object",
  "properties": {
    "user": {
      "type": "object",
      "properties": {
        "username": {
          "type": "string"
        },
        "email": {
          "type": "string"
        },
        "bio": {
          "type": "string"
        },
        "image": {
          "type": "string"
        }
      },
      "required": []
    }
  },
  "required": [
    "user"
  ]
}
```

### `NewArticleRequest`

```json
{
  "type": "object",
  "properties": {
    "article": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string"
        },
        "description": {
          "type": "string"
        },
        "body": {
          "type": "string"
        },
        "tagList": {
          "type": "array",
          "items": {
            "type": "string"
          }
        }
      },
      "required": [
        "title",
        "description",
        "body",
        "tagList"
      ]
    }
  },
  "required": [
    "article"
  ],
  "notes": [
    "tagList is required in practice. Omitting it throws 'dto.tagList is not iterable' and returns 500."
  ]
}
```

- tagList is required in practice. Omitting it throws 'dto.tagList is not iterable' and returns 500.

### `UpdateArticleRequest`

```json
{
  "type": "object",
  "properties": {
    "article": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string"
        },
        "description": {
          "type": "string"
        },
        "body": {
          "type": "string"
        }
      },
      "required": []
    }
  },
  "required": [
    "article"
  ]
}
```

### `NewCommentRequest`

```json
{
  "type": "object",
  "properties": {
    "comment": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string"
        }
      },
      "required": [
        "body"
      ]
    }
  },
  "required": [
    "comment"
  ]
}
```

## Error envelopes

| Status | Shape | Key order |
| --- | --- | --- |
| 400 | `Error400Domain` | `message, error, statusCode` |
| 401 | `Error401` | `message, statusCode` |
| 404 | `Error404` | `statusCode, message` |
| 500 (generic) | `Error500Generic` | `statusCode, message` |
| 500 (Prisma) | `Error500Prisma` | `statusCode, code, error, message` |

## Domain error messages

| Message | Routes |
| --- | --- |
| `This email is already used` | R01, R04 |
| `Article with same title already exist` | R08 |
| `You cannot edit article from other authors` | R09, R10 |
| `Cannot follow yourself` | R17 |
| `Comment not found` | R15 |
| `You cannot delete comment of different user` | R15 |

## Quirks that must survive the migration

A quirk is a behavior a reasonable engineer would "fix" during a rewrite and
thereby break parity. Each one is asserted by a named test in the regression suite.

### Q01

- **Routes**: R10
- **Severity**: contract-breaking
- **Behavior**: DELETE /api/articles/{slug} returns 200 with the body {}. The response has no 'article' key at all.
- **Why**: ArticlesService.delete calls prisma.article.delete() without returning it, so the controller wraps undefined.

### Q02

- **Routes**: R15
- **Severity**: contract-breaking
- **Behavior**: DELETE /api/articles/{slug}/comments/{commentId} returns 200 with the body {}. There is no 'comment' key.
- **Why**: CommentsService.delete awaits the delete and returns nothing.

### Q03

- **Routes**: R08,R11,R14,R17,R01,R02
- **Severity**: contract-breaking
- **Behavior**: Every create route returns 200, not 201.
- **Why**: @HttpCode(200) on each create handler.

### Q04

- **Routes**: R10,R12,R15,R18
- **Severity**: contract-breaking
- **Behavior**: Every delete route returns 200, not 204.
- **Why**: NestJS defaults to 200 for DELETE when @HttpCode is absent.

### Q05

- **Routes**: R03,R04,R16
- **Severity**: contract-breaking
- **Behavior**: User.bio and User.image are empty strings when unset. Profile.bio and Profile.image are null when unset. The same underlying column produces two different JSON representations.
- **Why**: UserDTO.map coalesces with '|| ""'. ProfileDTO.map copies the raw nullable column.

### Q06

- **Routes**: R05,R07,R08,R09,R11,R12
- **Severity**: contract-breaking
- **Behavior**: Article.tagList is sorted alphabetically. Input ["zeta","alpha"] is returned as ["alpha","zeta"].
- **Why**: ArticleDTO.map calls .map(...).sort() on the tag names.

### Q07

- **Routes**: R05,R07,R08,R09,R11,R12
- **Severity**: contract-breaking
- **Behavior**: The article JSON key order is tagList, title, slug, description, body, author, favorited, favoritesCount, createdAt, updatedAt. tagList comes first.
- **Why**: tagList is the only ArticleDTO property with a class initializer, so it is the first property created.

### Q08

- **Routes**: R01,R02,R03,R04
- **Severity**: contract-breaking
- **Behavior**: The user JSON key order is username, email, bio, image, token. The class declares email first.
- **Why**: The properties are created on first assignment, and UserDTO.map assigns username first.

### Q09

- **Routes**: R05,R06
- **Severity**: contract-breaking
- **Behavior**: limit defaults to 20 and is clamped to a maximum of 20. limit=100 returns 20 articles. limit=0 returns 0 articles.
- **Why**: ArticlesService.limit returns Math.min(query.limit ?? 20, 20).

### Q10

- **Routes**: R05,R06
- **Severity**: contract-breaking
- **Behavior**: articlesCount is the total number of articles matching the filters, not the number returned in this page. With 27 articles and limit=5 the response carries articlesCount 27 and 5 articles.
- **Why**: A separate count query runs in the same transaction.

### Q11

- **Routes**: R05
- **Severity**: contract-breaking
- **Behavior**: The author and favorited query filters match on a SUBSTRING of the username. The tag filter is an EXACT match.
- **Why**: author uses contains, favorited uses a nested contains, tag uses equality.

### Q12

- **Routes**: R05,R13,R19
- **Severity**: contract-breaking
- **Behavior**: Articles and comments are ordered by id descending. Tags are ordered by name ascending.
- **Why**: orderBy id desc for articles and comments, orderBy name asc for tags.

### Q13

- **Routes**: R01,R02,R04,R08,R09,R14
- **Severity**: contract-breaking
- **Behavior**: REQUEST VALIDATION NEVER RUNS. Registering with email 'not-an-email' and password 'x' succeeds with 200. The class-validator decorators on the nested DTOs are never evaluated.
- **Why**: The envelope DTOs (NewUserRequest, NewArticleRequest, and so on) declare their inner property without @ValidateNested, and the global ValidationPipe validates only decorated properties of the root object.
- **Note**: This is the single most important quirk. The target must either reproduce it or change the contract deliberately. See specs/api/contract.md decision D-2.

### Q14

- **Routes**: R01,R02,R08,R14
- **Severity**: contract-breaking
- **Behavior**: A request missing its required top-level key returns 500 with the body {"statusCode":500,"message":"Internal server error"}. This includes an empty body and a body of {}.
- **Why**: The handler dereferences the missing key and the TypeError reaches the default exception handler.

### Q15

- **Routes**: R08
- **Severity**: contract-breaking
- **Behavior**: Creating an article without tagList returns 500. The article payload is {article:{title,description,body,tagList}} and tagList is mandatory in practice even though the DTO declares a default of [].
- **Why**: The nested DTO is never instantiated, so the class default never applies, and the service iterates an undefined value.

### Q16

- **Routes**: R01
- **Severity**: contract-breaking
- **Behavior**: A unique constraint violation returns 500 with the body {"statusCode":500,"code":"P2002","error":"Internal Server Error","message":"<Prisma text>"}.
- **Why**: The not-found filter catches every known Prisma error but re-throws anything that is not P2025, and the default handler renders it.

### Q17

- **Routes**: R07,R13,R16
- **Severity**: information-disclosure
- **Behavior**: The 404 body leaks the raw Prisma error, which contains an ABSOLUTE FILESYSTEM PATH and a SOURCE-CODE SNIPPET with line numbers.
- **Why**: The EntityNotFoundFilter sends exception.message verbatim.
- **Note**: This is both a contract quirk and a security finding. The regression suite must normalize the path and snippet. The security reviewer must decide whether to keep the leak.

### Q18

- **Routes**: R03,R04,R05,R06,R07,R08,R09,R10,R11,R12,R13,R14,R15,R16,R17,R18
- **Severity**: contract-breaking
- **Behavior**: The auth scheme match is CASE-INSENSITIVE. 'Authorization: token <jwt>' authenticates. 'Authorization: Bearer <jwt>' does not.
- **Why**: passport-jwt's fromAuthHeaderWithScheme compares the scheme case-insensitively.

### Q19

- **Routes**: R11,R12,R17,R18
- **Severity**: contract-breaking
- **Behavior**: Favoriting an already-favorited article, unfavoriting a non-favorited one, following an already-followed user, and unfollowing a not-followed user all return 200 with the unchanged state.
- **Why**: The services short-circuit when the relation already exists or already does not.

### Q20

- **Routes**: R07,R13,R16
- **Severity**: testability
- **Behavior**: The 404 message text is machine-specific because it contains an absolute path and a source snippet. It cannot be compared byte-for-byte across machines.
- **Why**: Same root cause as Q17.
- **Note**: Golden snapshots must normalize this message to a stable token before comparison.

### Q21

- **Routes**: R04
- **Severity**: contract-breaking
- **Behavior**: PUT /api/user returns a NEW token. After a username change the token payload carries the new username.
- **Why**: The token is minted from the updated user on every user response.

### Q22

- **Routes**: R02
- **Severity**: contract-breaking
- **Behavior**: Logging in with an unknown email returns 401, identical to a wrong password. The response does not distinguish the two.
- **Why**: validateUser returns null for both cases and the local guard raises Unauthorized.


/**
 * Shared request and response contracts for the Conduit API.
 *
 * OWNERSHIP: the platform slice owns this file. Every slice imports from here
 * and never redefines a shared type locally.
 *
 * These types are derived from specs/api/realworld-express.openapi.yaml and
 * mirror the observed legacy wire format exactly, including key order and the
 * difference between an empty string and null.
 *
 * Key order matters. The golden JSON snapshots compare serialized bytes, so the
 * order of the properties below is the order of the properties on the wire.
 */

/** The global route prefix. Every legacy route lives under it. */
export const API_PREFIX = '/api';

/** A user, without credentials. */
export interface User {
  username: string;
  email: string;
  /** An empty string when the user has not set a bio. Never null. */
  bio: string;
  /** An empty string when the user has not set an image. Never null. */
  image: string;
}

/** A user plus a JWT. */
export interface UserWithToken extends User {
  /** A JWT whose payload is `{ username, sub }`. */
  token: string;
}

export interface UserResponse {
  user: UserWithToken;
}

/**
 * A user's public profile.
 *
 * Unlike User, `bio` and `image` are null when unset. The same database column
 * produces two different JSON representations depending on which DTO renders
 * it. That is the legacy behavior and it is preserved.
 */
export interface Profile {
  username: string;
  bio: string | null;
  image: string | null;
  /** Whether the requesting user follows this user. */
  following: boolean;
}

export interface ProfileResponse {
  profile: Profile;
}

/** An article. */
export interface Article {
  /** The tag names, sorted alphabetically. Not in creation order. */
  tagList: string[];
  title: string;
  slug: string;
  description: string;
  body: string;
  author: Profile;
  /** Whether the requesting user has favorited this article. */
  favorited: boolean;
  favoritesCount: number;
  /** An ISO 8601 timestamp. */
  createdAt: string;
  /** An ISO 8601 timestamp. */
  updatedAt: string;
}

export interface SingleArticleResponse {
  article: Article;
}

export interface MultipleArticlesResponse {
  articles: Article[];
  /** The total number of matching articles, not the size of this page. */
  articlesCount: number;
}

/** A comment. */
export interface Comment {
  id: number;
  body: string;
  author: Profile;
  createdAt: string;
  updatedAt: string;
}

export interface SingleCommentResponse {
  comment: Comment;
}

export interface MultipleCommentsResponse {
  comments: Comment[];
}

export interface TagsResponse {
  /** Every tag name, sorted ascending. */
  tags: string[];
}

/**
 * The body of both delete routes.
 *
 * The legacy app returns an empty object, not `{ article }` or `{ comment }`.
 * See quirk Q01 and Q02 in specs/legacy/legacy-api-contract.json.
 */
export interface EmptyResponse {}

/* ---------------------------------------------------------------- requests */

export interface NewUser {
  username: string;
  email: string;
  password: string;
}

export interface NewUserRequest {
  user: NewUser;
}

export interface LoginUser {
  email: string;
  password: string;
}

export interface LoginUserRequest {
  user: LoginUser;
}

/** Every field is optional. An omitted field keeps its current value. */
export interface UpdateUser {
  username?: string;
  email?: string;
  bio?: string;
  image?: string;
}

export interface UpdateUserRequest {
  user: UpdateUser;
}

export interface NewArticle {
  title: string;
  description: string;
  body: string;
  /**
   * Required in practice. Omitting it makes the legacy app fail with 500,
   * because the DTO default never applied to the nested object.
   */
  tagList: string[];
}

export interface NewArticleRequest {
  article: NewArticle;
}

/** Every field is optional. An omitted field keeps its current value. */
export interface UpdateArticle {
  title?: string;
  description?: string;
  body?: string;
}

export interface UpdateArticleRequest {
  article: UpdateArticle;
}

export interface NewComment {
  body: string;
}

export interface NewCommentRequest {
  comment: NewComment;
}

/* ------------------------------------------------------------------ query */

/**
 * Pagination.
 *
 * `limit` defaults to 20 and is clamped to a maximum of 20. `limit=0` returns
 * zero articles while `articlesCount` still reports the total.
 */
export interface PagedQuery {
  limit?: number;
  offset?: number;
}

export interface ArticlesListQuery extends PagedQuery {
  /** Matches on a substring of the username. */
  author?: string;
  /** Matches on a substring of the username of a user who favorited the article. */
  favorited?: string;
  /** Matches the tag name exactly. */
  tag?: string;
}

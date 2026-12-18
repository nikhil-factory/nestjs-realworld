/**
 * Shared authentication contracts.
 *
 * OWNERSHIP: the platform slice owns this file.
 *
 * The header scheme is `Token`, not `Bearer`. The scheme match is
 * case-insensitive, which is the legacy behavior and is preserved.
 *
 * See specs/adr/0004-auth-middleware.md.
 */
import type { NextFunction, Request, Response } from 'express';

/** The scheme name. `Bearer` is not accepted. */
export const AUTH_SCHEME = 'Token';

/** The header the scheme and the token are read from. */
export const AUTH_HEADER = 'authorization';

/** How much authentication a route needs. */
export type AuthLevel = 'none' | 'optional' | 'required';

/** The authenticated principal. */
export interface AuthUser {
  id: number;
  /** The username. The legacy column is named `name`. */
  name: string;
  email: string;
  bio: string | null;
  image: string | null;
}

/** The JWT payload. */
export interface TokenPayload {
  username: string;
  /** The numeric user id. */
  sub: number;
  iat?: number;
  exp?: number;
}

/** A request that may carry an authenticated user. */
export interface AuthenticatedRequest extends Request {
  /** Undefined for an anonymous request. */
  user?: AuthUser;
}

/** The signature of both auth middlewares. */
export type AuthMiddleware = (
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
) => void;

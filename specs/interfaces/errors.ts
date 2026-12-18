/**
 * Shared error contracts.
 *
 * OWNERSHIP: the platform slice owns this file.
 *
 * The legacy app emits several different error shapes, and clients depend on
 * all of them, including their inconsistent key order. The shapes below are
 * reproduced exactly. Exactly one middleware renders them, so a slice cannot
 * invent a new shape.
 *
 * See specs/adr/0002-error-envelope.md.
 */

/** A domain rejection. 400. */
export interface DomainErrorBody {
  message: string;
  error: 'Bad Request';
  statusCode: 400;
}

/** An unauthenticated request. 401. There is no `error` key. */
export interface UnauthorizedErrorBody {
  message: 'Unauthorized';
  statusCode: 401;
}

/** A missing record. 404. */
export interface NotFoundErrorBody {
  statusCode: 404;
  message: string;
}

/** An unhandled error. 500. */
export interface InternalErrorBody {
  statusCode: 500;
  message: string;
}

/** A Prisma error that escaped the not-found mapping. 500. */
export interface PrismaErrorBody {
  statusCode: 500;
  code: string;
  error: 'Internal Server Error';
  message: string;
}

export type ErrorBody =
  | DomainErrorBody
  | UnauthorizedErrorBody
  | NotFoundErrorBody
  | InternalErrorBody
  | PrismaErrorBody;

/**
 * The stable ending of the not-found message.
 *
 * The legacy message embedded an absolute filesystem path and a source-code
 * snippet. Those are removed, so the message is identical across machines and
 * the golden snapshots can compare it. See divergence D-4 in
 * specs/api/contract.md.
 */
export const NOT_FOUND_MESSAGE =
  'An operation failed because it depends on one or more records that were required but not found. No record was found for a query.';

/** The literal body of an unhandled error. */
export const INTERNAL_ERROR_MESSAGE = 'Internal server error';

/**
 * A domain rejection. Renders as a 400 with the legacy body shape.
 *
 * The message strings are exact and are asserted byte for byte by the
 * regression suite.
 */
export class DomainError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'DomainError';
  }
}

/** A missing record. Renders as a 404. */
export class NotFoundError extends Error {
  constructor(message: string = NOT_FOUND_MESSAGE) {
    super(message);
    this.name = 'NotFoundError';
  }
}

/** An unauthenticated request. Renders as a 401. */
export class UnauthorizedError extends Error {
  constructor(message: string = 'Unauthorized') {
    super(message);
    this.name = 'UnauthorizedError';
  }
}

/**
 * An unexpected failure. Renders as a 500 with the generic body.
 *
 * The cause is logged, never sent to the client.
 */
export class InternalError extends Error {
  constructor(readonly cause?: unknown) {
    super(INTERNAL_ERROR_MESSAGE);
    this.name = 'InternalError';
  }
}

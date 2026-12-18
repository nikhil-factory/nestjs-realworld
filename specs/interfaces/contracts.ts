/**
 * The shared contract entry point.
 *
 * OWNERSHIP: the platform slice owns this file.
 *
 * Slice agents import from here, never from an individual module, so that a
 * rename inside `specs/interfaces/` is a one-line change:
 *
 *     import type { Article, NewArticleRequest } from '../../specs/interfaces/contracts';
 */

export * from './api';
export * from './auth';
export * from './errors';

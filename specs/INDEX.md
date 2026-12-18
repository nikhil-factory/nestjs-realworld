# Spec Index

Every document in the spec set, what it is authoritative for, and who owns it.

## Authority levels

| Level | Meaning |
| --- | --- |
| **Authoritative** | When two documents disagree, this one wins for the subject it covers. |
| **Derived** | Generated from an authoritative document. Never edited by hand. |
| **Informational** | Context for humans. Never a source of truth. |

## The documents

| Document | Authority | Covers | Owner |
| --- | --- | --- | --- |
| `specs/legacy/legacy-api-contract.json` | **Authoritative** | What the API does today. Every route, schema, status code, error body, and quirk. | spec-integrator |
| `specs/legacy/legacy-api-contract.md` | Derived | The same contract, human readable. | spec-integrator |
| `specs/api/realworld-express.openapi.yaml` | **Authoritative** | The target API contract. The CI baseline the served document is diffed against. | spec-integrator |
| `specs/api/contract.md` | **Authoritative** | The prose contract: auth, error envelopes, pagination, and the deliberate divergences. | spec-integrator |
| `specs/adr/0001-layering.md` | **Authoritative** | How the code is structured. | architecture-architect |
| `specs/adr/0002-error-envelope.md` | **Authoritative** | The error shapes and the error pipeline. | architecture-architect |
| `specs/adr/0003-validation.md` | **Authoritative** | How requests are validated, and why the legacy permissiveness is preserved. | architecture-architect |
| `specs/adr/0004-auth-middleware.md` | **Authoritative** | The `Token` scheme, the JWT, and the two auth middlewares. | architecture-architect |
| `specs/adr/0005-config-and-secrets.md` | **Authoritative** | Every environment variable, and the fail-fast boot behavior. | architecture-architect |
| `specs/adr/0006-test-seams.md` | **Authoritative** | How the app is constructed so tests can inject a database and a clock. | architecture-architect |
| `specs/adr/0007-database-postgres.md` | **Authoritative** | The SQLite to Postgres change and the one behavior it alters. | architecture-architect |
| `specs/interfaces/*.ts` | **Authoritative** | The shared TypeScript contracts every slice imports. | platform-implementer |
| `specs/ownership.yaml` | **Authoritative** | Which slice owns which path. | spec-integrator |
| `specs/testing/regression-plan.md` | **Authoritative** | How the contract is enforced on every pull request. | test-strategist |
| `docs/api-parity.md` | Derived | The route-by-route proof that the contract did not change. | ci-engineer |

## Precedence

When two documents disagree:

1. **What the API does** is decided by `specs/legacy/legacy-api-contract.json`.
2. **How the code is structured** is decided by the ADRs.
3. The OpenAPI document restates the legacy contract and must be changed to match it, never the
   other way around.
4. The regression plan asserts what the legacy contract records. If the plan asserts something the
   contract does not, the plan is wrong.

The only exception is a deliberate divergence, and every one of them is listed in
`specs/api/contract.md` under "Divergences" with a reason and an owner decision.

## Conflicts resolved

The phase-1 integrator found and resolved these conflicts:

| Conflict | Resolution |
| --- | --- |
| The legacy served OpenAPI document declared `http`/`bearer` while the runtime authenticated with the `Token` scheme. | The runtime wins. The target document declares `apiKey` with scheme `Token`. Recorded as divergence D-1. |
| The legacy served document was OpenAPI `3.0.0`; the target baseline is `3.1.0`. | Accepted as a documentation-only change. Recorded as divergence D-3. |
| The legacy 404 body leaked an absolute path and a source snippet. | The shape and the final sentence are preserved; the leak is removed. Recorded as divergence D-4. |
| The legacy `class-validator` decorators imply validation that never ran. | ADR 0003 records that the migration preserves the permissive behavior and that hardening is a separate proposal. Recorded as divergence D-2. |
| Postgres `LIKE` is case-sensitive where SQLite `LIKE` was not. | ADR 0007 accepts case-sensitive matching and flags it for an owner decision. Recorded as divergence D-5. |

## Phase exit conditions

- **Phase 1 is complete** when the legacy contract exists, the OpenAPI baseline parses with 19
  operations whose `operationId` values match the legacy operation ids, every `$ref` resolves, the
  ADR set is internally consistent, and `specs/ownership.yaml` covers the repository with no
  unowned path.
- **Phase 2 is complete** when every slice PR is open, green, and reviewed.
- **Phase 3 is complete** when every slice PR is merged to `develop` and `develop` is green.

## Status

| Artifact | Status |
| --- | --- |
| Legacy contract | Verified against the running legacy app on 2026-12-18 |
| OpenAPI baseline | Parses, 19 operations, all refs resolve |
| ADRs | 7 accepted |
| Ownership | 12 slices, longest-glob precedence |
| Interfaces | Not yet landed. The platform slice lands `specs/interfaces/*` first. |
| Regression plan | Drafted, not yet executed against a real Postgres |

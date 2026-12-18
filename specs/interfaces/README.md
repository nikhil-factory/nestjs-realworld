# Shared Interfaces

These TypeScript contracts are the interface between the slices. Every slice imports from here
and never defines a shared type locally.

## Ownership

The **platform slice** owns this directory. No other slice edits it. If a slice needs a type that
does not exist, it asks the platform slice, or it proposes the change in its own PR and the
platform slice lands it.

The CI ownership gate enforces this. A pull request that touches `specs/interfaces/**` under a
branch that is not `feature/platform` fails with the owner named.

## Order of work

The platform slice lands these files **first**, in the same pull request that creates the
application factory, before any other slice starts. The other slices import them from `develop`.

## Rules

1. Never redefine a shared type locally. If a slice declares its own copy of `Article`, the
   contract can drift between the slice and the contract.
2. Never change a type to fit a slice's convenience. A type change is a contract change.
3. Import from `contracts.ts`, not from the individual modules. That way a rename is one line.
4. The key order of the response interfaces is the key order on the wire. The golden JSON snapshots
   compare serialized bytes, so moving a property in an interface moves it on the wire.

## Including this directory in the build

`specs/interfaces/` sits outside `src/`, so `tsconfig.json` must include it:

```json
{
  "include": ["src/**/*.ts", "specs/interfaces/**/*.ts"]
}
```

The build output must not ship the interfaces as separate files. They are type-only, so the
compiler erases them. Confirm that `tsc --noEmit` and `npm run build` both succeed.

## What lives where

| File | Contents |
| --- | --- |
| `api.ts` | Request and response types for every route, plus the query types. |
| `errors.ts` | The error body shapes and the typed error classes. |
| `auth.ts` | The `Token` scheme, the JWT payload, the user, and the middleware signatures. |
| `contracts.ts` | The entry point that re-exports the three modules. |

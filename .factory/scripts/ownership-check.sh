#!/usr/bin/env bash
#
# ownership-check.sh - fail when a pull request touches a path owned by another slice.
#
# Usage:
#   ownership-check.sh [base-ref]
#
# The slice for the current branch comes from the branch name feature/<slice>.
# Override it with OWNERSHIP_SLICE. OWNERSHIP_ALLOW takes a comma-separated list of
# extra globs a slice may touch without a violation; every use is printed so the
# exception is visible in the CI log.
#
# Exit codes: 0 pass, 1 violation, 2 usage or configuration error.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

BASE="${1:-origin/develop}"
OWNERSHIP_FILE="${OWNERSHIP_FILE:-specs/ownership.yaml}"
ALLOW="${OWNERSHIP_ALLOW:-}"

if [ ! -f "$OWNERSHIP_FILE" ]; then
  printf 'ownership: %s not found\n' "$OWNERSHIP_FILE" >&2
  exit 2
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
SLICE="${OWNERSHIP_SLICE:-}"
if [ -z "$SLICE" ]; then
  case "$BRANCH" in
    feature/*) SLICE="${BRANCH#feature/}" ;;
  esac
fi

if ! git rev-parse --verify --quiet "$BASE" >/dev/null 2>&1; then
  printf 'ownership: base ref %s not found locally; fetching\n' "$BASE" >&2
  git fetch origin "$BASE" >/dev/null 2>&1 || true
fi

python3 - "$OWNERSHIP_FILE" "$SLICE" "$BRANCH" "$ALLOW" "$BASE" <<'PY'
import fnmatch
import subprocess
import sys

ownership_file, slice, branch, allow, base = sys.argv[1:6]
allow_globs = [g.strip() for g in allow.split(",") if g.strip()]


def parse_ownership(path):
    """Parse the constrained ownership.yaml shape without a YAML dependency."""
    slices = []
    current = None
    in_paths = False
    with open(path) as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            stripped = line.strip()
            if not stripped or stripped.startswith("#"):
                continue
            indent = len(line) - len(line.lstrip())
            if stripped.startswith("- id:"):
                if current:
                    slices.append(current)
                current = {"id": stripped.split(":", 1)[1].strip(), "owner": "", "paths": []}
                in_paths = False
            elif stripped.startswith("owner:") and current is not None:
                current["owner"] = stripped.split(":", 1)[1].strip()
                in_paths = False
            elif stripped.startswith("paths:") and current is not None:
                in_paths = True
            elif stripped.startswith("- ") and in_paths and current is not None:
                current["paths"].append(stripped[2:].strip().strip('"').strip("'"))
            elif indent == 0:
                in_paths = False
    if current:
        slices.append(current)
    return slices


def glob_match(path, glob):
    if glob.endswith("/**"):
        prefix = glob[:-3]
        return path == prefix or path.startswith(prefix + "/")
    if "**/" in glob:
        head, tail = glob.split("**/", 1)
        if not path.startswith(head):
            return False
        return fnmatch.fnmatch(path[len(head):], tail)
    return fnmatch.fnmatch(path, glob)


def best_owner(path, slices):
    """Longest matching glob wins, so src/routes/articles/comments/** beats
    src/routes/articles/**. A true tie is an ambiguity."""
    best_len = -1
    best = []
    for s in slices:
        for glob in s["paths"]:
            if glob_match(path, glob):
                length = len(glob)
                if length > best_len:
                    best_len = length
                    best = [s]
                elif length == best_len:
                    best.append(s)
    ids = []
    for s in best:
        if s["id"] not in ids:
            ids.append(s["id"])
    owners = {s["id"]: s["owner"] for s in slices}
    return ids, owners


slices = parse_ownership(ownership_file)

try:
    changed = subprocess.run(
        ["git", "diff", "--name-only", base + "...HEAD"],
        capture_output=True, text=True, check=False,
    ).stdout.split()
except FileNotFoundError:
    print("ownership: git not available", file=sys.stderr)
    sys.exit(2)

if not changed:
    print("ownership: no changed files against %s, nothing to check" % base)
    sys.exit(0)

if not slice:
    print("ownership: branch %s has no feature/<slice> name; skipping the slice check" % branch)
    print("ownership: %d file(s) changed" % len(changed))
    sys.exit(0)

violations = []
for path in changed:
    if any(glob_match(path, g) for g in allow_globs):
        print("ownership: allowed by OWNERSHIP_ALLOW: %s" % path)
        continue
    ids, owners = best_owner(path, slices)
    if not ids:
        violations.append((path, None, "no slice owns this path; add it to specs/ownership.yaml"))
    elif len(ids) > 1:
        violations.append((path, ids, "ambiguous ownership"))
    elif ids[0] != slice:
        owner = owners.get(ids[0], "unknown")
        violations.append((path, ids, "owned by slice '%s' (owner: %s)" % (ids[0], owner)))

if violations:
    print("")
    print("ownership check FAILED for slice '%s' on %s" % (slice, branch))
    for path, ids, reason in violations:
        if ids:
            print("  %s -> %s" % (path, reason))
        else:
            print("  %s -> %s" % (path, reason))
    print("")
    print("Do not edit another slice's paths. Ask that slice's owner to make the change,")
    print("or land the shared contract in specs/interfaces/ first.")
    sys.exit(1)

print("ownership check passed: %d file(s), all owned by slice '%s'" % (len(changed), slice))
PY

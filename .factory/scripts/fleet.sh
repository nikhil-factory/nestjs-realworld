#!/usr/bin/env bash
#
# fleet.sh - orchestrate the NestJS to Express 5 migration fleet.
#
# Usage:
#   fleet.sh status
#   fleet.sh phase1 [--dry-run]
#   fleet.sh phase2 [--dry-run]
#   fleet.sh phase3 [pr-number ...]
#   fleet.sh merge  [pr-number ...]
#   fleet.sh phase4
#   fleet.sh phase5
#   fleet.sh phase6
#   fleet.sh ledger
#
# Every agent run is recorded in .fleet/ledger.jsonl so the eval harness can score
# agents from evidence rather than from impression.
#
# Requires: droid CLI, gh CLI, git. Written for bash 3.2 so it runs on macOS.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

FLEET_DIR="$ROOT/.fleet"
LEDGER="$FLEET_DIR/ledger.jsonl"
RUNS_DIR="$FLEET_DIR/runs"
PROMPTS_DIR="$ROOT/.factory/prompts"
MISSIONS_DIR="$ROOT/.factory/missions"
WORKTREES_DIR="$ROOT/.worktrees"
BASE_BRANCH="${BASE_BRANCH:-develop}"
MAIN_BRANCH="${MAIN_BRANCH:-main}"
AUTO_LEVEL="${AUTO_LEVEL:-medium}"

mkdir -p "$FLEET_DIR" "$RUNS_DIR"

log() { printf '[fleet %s] %s\n' "$(date -u +%H:%M:%S)" "$*" >&2; }
die() { printf 'fleet: %s\n' "$*" >&2; exit 1; }
now_iso() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# Phase 2 slices in dependency order. The platform slice lands first because it
# provides specs/interfaces/* that every other slice imports.
ALL_SLICES="platform auth articles comments profiles tags regression ci aws docs"
PARALLEL_SLICES="auth articles comments profiles tags regression ci aws docs"

# Which droid implements a given slice.
slice_agent() {
  case "$1" in
    platform)   echo "platform-implementer" ;;
    auth)       echo "auth-implementer" ;;
    articles|comments|profiles|tags) echo "feature-implementer" ;;
    regression) echo "regression-suite-engineer" ;;
    ci)         echo "ci-engineer" ;;
    aws)        echo "container-aws-engineer" ;;
    docs)       echo "docs-engineer" ;;
    *)          echo "" ;;
  esac
}

# The prompt file a slice agent reads. feature-implementer takes its slice as an
# argument, so its prompt is templated.
slice_prompt() {
  case "$1" in
    platform)   echo "$PROMPTS_DIR/platform.md" ;;
    auth)       echo "$PROMPTS_DIR/auth.md" ;;
    articles|comments|profiles|tags)
      printf '%s/%s.md\n' "$PROMPTS_DIR" "$1" ;;
    regression) echo "$PROMPTS_DIR/regression.md" ;;
    ci)         echo "$PROMPTS_DIR/ci.md" ;;
    aws)        echo "$PROMPTS_DIR/aws.md" ;;
    docs)       echo "$PROMPTS_DIR/docs.md" ;;
    *)          echo "" ;;
  esac
}

# run_agent <phase> <agent> <slice> <branch> <workdir> <prompt-file> [extra args...]
# Runs one droid headlessly and appends a row to the ledger.
run_agent() {
  phase="$1"; agent="$2"; slice="$3"; branch="$4"; workdir="$5"; prompt="$6"
  shift 6
  started="$(now_iso)"
  stamp="$(date -u +%Y%m%dT%H%M%SZ)"
  logfile="$RUNS_DIR/${phase}-${agent}-${slice}-${stamp}.log"
  log "start $agent (slice=$slice) -> ${logfile##*/}"
  set +e
  droid exec --cwd "$workdir" -f "$prompt" -o json --auto "$AUTO_LEVEL" "$@" >"$logfile" 2>&1
  code=$?
  set -e
  ended="$(now_iso)"
  if [ "$code" -eq 0 ]; then status="ok"; else status="failed"; fi
  printf '{"phase":"%s","agent":"%s","slice":"%s","branch":"%s","started":"%s","ended":"%s","status":"%s","exit":%s,"log":"%s"}\n' \
    "$phase" "$agent" "$slice" "$branch" "$started" "$ended" "$status" "$code" "${logfile#$ROOT/}" >>"$LEDGER"
  log "done  $agent (slice=$slice) status=$status exit=$code"
  return "$code"
}

# create_worktree <slice>
create_worktree() {
  slice="$1"
  branch="feature/$slice"
  target="$WORKTREES_DIR/$slice"
  if [ -d "$target" ]; then
    log "worktree $slice already exists"
    return 0
  fi
  git fetch origin "$BASE_BRANCH" >/dev/null 2>&1 || true
  if git show-ref --verify --quiet "refs/heads/$branch"; then
    git worktree add "$target" "$branch" >/dev/null
  else
    git worktree add "$target" -b "$branch" "origin/$BASE_BRANCH" >/dev/null 2>&1 \
      || git worktree add "$target" -b "$branch" "$BASE_BRANCH" >/dev/null
  fi
  log "worktree $slice ready at $target"
}

cmd_status() {
  echo "== fleet ledger =="
  if [ -s "$LEDGER" ]; then
    tail -n 40 "$LEDGER"
  else
    echo "(no runs recorded yet)"
  fi

  echo
  echo "== open pull requests =="
  if command -v gh >/dev/null 2>&1; then
    gh pr list --state open --limit 50 \
      --json number,title,headRefName,baseRefName,isDraft \
      --template '{{range .}}{{.number}}\t{{.headRefName}} -> {{.baseRefName}}\t{{.title}}{{"\n"}}{{end}}' \
      2>/dev/null || echo "(gh unavailable or not authenticated)"
  else
    echo "(gh not installed)"
  fi

  echo
  echo "== worktrees =="
  git worktree list 2>/dev/null || echo "(not a git repository)"

  echo
  echo "== phase =="
  if [ -s "specs/legacy/legacy-api-contract.json" ] && [ -s "specs/api/realworld-express.openapi.yaml" ]; then
    echo "phase 1 complete: the spec set exists"
    echo "next: phase 2 (slice PRs) via '.factory/scripts/fleet.sh phase2'"
  elif [ -s "specs/legacy/legacy-api-contract.json" ]; then
    echo "phase 1 in progress: the OpenAPI baseline is missing"
    echo "next: run the contract-spec-writer droid"
  else
    echo "phase 1 not started: the legacy contract is missing"
    echo "next: run the discovery-analyst droid"
  fi
}

cmd_phase1() {
  mission="$MISSIONS_DIR/phase-1.md"
  [ -f "$mission" ] || die "missing $mission"
  log "running phase 1 mission"
  droid exec --mission -f "$mission" -o json --auto "$AUTO_LEVEL" 2>&1 | tee "$RUNS_DIR/phase-1-mission.log"
}

cmd_phase2() {
  create_worktree "platform"
  run_agent 2 "platform-implementer" "platform" "feature/platform" \
    "$WORKTREES_DIR/platform" "$PROMPTS_DIR/platform.md" \
    || die "the platform slice failed; the other slices depend on it"

  for slice in $PARALLEL_SLICES; do
    create_worktree "$slice"
  done

  pids=""
  for slice in $PARALLEL_SLICES; do
    agent="$(slice_agent "$slice")"
    prompt="$(slice_prompt "$slice")"
    [ -f "$prompt" ] || die "missing prompt $prompt"
    run_agent 2 "$agent" "$slice" "feature/$slice" \
      "$WORKTREES_DIR/$slice" "$prompt" \
      --append-system-prompt "Your slice is '$slice'. Implement only the routes that slice owns." &
    pids="$pids $!"
  done

  failed=0
  for pid in $pids; do
    wait "$pid" || failed=1
  done
  [ "$failed" -eq 0 ] || die "one or more slice agents failed; see $RUNS_DIR"
  log "phase 2 complete: every slice PR is open"
}

cmd_phase3() {
  if [ "$#" -gt 0 ]; then
    prs="$*"
  else
    prs="$(gh pr list --state open --base "$BASE_BRANCH" --json number --jq '.[].number' 2>/dev/null || true)"
  fi
  [ -n "$prs" ] || die "no open pull requests to review"

  for pr in $prs; do
    log "reviewing PR #$pr"
    for reviewer in code-reviewer spec-conformance-reviewer security-reviewer; do
      run_agent 3 "$reviewer" "review" "pr-$pr" "$ROOT" "$PROMPTS_DIR/review.md" \
        --append-system-prompt "Review pull request #$pr." &
    done
    wait
  done
  log "phase 3 complete: review findings are posted on the pull requests"
}

cmd_merge() {
  if [ "$#" -gt 0 ]; then
    prs="$*"
  else
    prs="$(gh pr list --state open --base "$BASE_BRANCH" --json number --jq '.[].number' 2>/dev/null || true)"
  fi
  [ -n "$prs" ] || die "no open pull requests to merge"
  run_agent 3 "merge-coordinator" "merge" "develop" "$ROOT" "$PROMPTS_DIR/merge.md" \
    --append-system-prompt "Merge these pull requests: $prs"
}

cmd_phase4() {
  run_agent 4 "release-manager" "release" "$MAIN_BRANCH" "$ROOT" "$PROMPTS_DIR/release.md"
  run_agent 4 "deploy-operator" "deploy" "$MAIN_BRANCH" "$ROOT" "$PROMPTS_DIR/deploy.md"
}

cmd_phase5() {
  run_agent 5 "eval-agent" "eval" "$BASE_BRANCH" "$ROOT" "$PROMPTS_DIR/eval.md"
  run_agent 5 "evolution-agent" "evolution" "$BASE_BRANCH" "$ROOT" "$PROMPTS_DIR/evolution.md"
}

cmd_phase6() {
  run_agent 6 "template-extractor" "template" "$BASE_BRANCH" "$ROOT" "$PROMPTS_DIR/template.md"
}

cmd_ledger() {
  [ -s "$LEDGER" ] && cat "$LEDGER" || echo "(no runs recorded yet)"
}

case "${1:-status}" in
  status)  cmd_status ;;
  phase1)  cmd_phase1 ;;
  phase2)  cmd_phase2 ;;
  phase3)  shift; cmd_phase3 "$@" ;;
  merge)   shift; cmd_merge "$@" ;;
  phase4)  cmd_phase4 ;;
  phase5)  cmd_phase5 ;;
  phase6)  cmd_phase6 ;;
  ledger)  cmd_ledger ;;
  *)       die "unknown command: $1. Try status, phase1..phase6, merge, ledger." ;;
esac

---
description: Show the migration fleet's current phase, agent ledger, open pull requests, and CI state
---

Report the fleet's current state.

1. Run `.factory/scripts/fleet.sh status` for the ledger summary, the open PR table, and the CI
   state.
2. Read `.fleet/ledger.jsonl` for the per-agent run history and report the most recent run of each
   agent with its duration and status.
3. Compare the current state to the phase exit conditions in `PLAN.md` and report which phase the
   fleet is in and what the next action is.
4. Report blockers explicitly: an open phase-1 owner action, a failing required check, an
   unaddressed blocking review finding, or a slice PR with no reviewer.

Rules:
- Report facts from the ledger and GitHub, not an impression.
- Name the next action. A status report without a next action is not useful.

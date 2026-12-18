---
description: Score the fleet agents from PR evidence and propose prompt improvements
argument-hint: [agent-name]
---

Run the evaluation harness.

1. Read `AGENTS.md`, `evals/reports/`, and `evals/proposals/` if they exist.
2. Run `eval-agent` to collect the evidence for every PR, score each agent, and write:
   - `evals/scores.jsonl`
   - `evals/reports/<agent>.md`
   - `evals/proposals/` for agents with a systematic failure
3. Compare against the previous run in `evals/scores.jsonl` and report the deltas, attributing a
   delta to a droid version change only when the version actually changed.
4. If `$ARGUMENTS` names an agent, scope the report to that agent. Otherwise report every agent.

Rules:
- Every number comes from a command output or a PR artifact. A missing component is `null`,
  never an estimate.
- An agent with no PRs is `no data`, not zero.
- Do not change any droid prompt. Propose; a human approves.

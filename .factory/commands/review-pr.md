---
description: Review a pull request with the full reviewer fleet and fix what they find
argument-hint: <pr-number>
---

Review pull request `$ARGUMENTS` with the reviewer fleet.

1. Read `AGENTS.md` and `specs/INDEX.md`.
2. Get the PR's shape:
   `gh pr view $ARGUMENTS --json title,body,files,commits,headRefName`.
3. Run the three reviewers in parallel, each as its own droid:
   - `code-reviewer` for correctness and contract breaks
   - `spec-conformance-reviewer` for conformance to the slice spec
   - `security-reviewer` for STRIDE and OWASP issues CI cannot decide
4. Collect the findings and de-duplicate them.
5. Run `fix-implementer` on the same branch to fix the valid findings, dispute the invalid ones
   with a reason, and escalate the ones that would change the public contract.
6. Push to the same branch so the PR updates.
7. Report: findings by severity, what was fixed, what was disputed, and what was escalated.

Rules:
- Only substantiated findings. No style preferences.
- The fix stays on the PR's branch. No second PR.
- The public contract never changes as a side effect of a fix.

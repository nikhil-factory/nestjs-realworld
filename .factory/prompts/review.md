# Review fan-out

<!-- fleet prompt: phase 3 review -->

You are reviewing pull request #{pr} against `develop`.

The review target is the diff of the pull request. Read it with `gh pr diff {pr}` and read the
commits with `gh pr view {pr} --json commits,files`.

Check, in this order:

1. **Contract conformance.** Does every route the slice owns behave exactly as
   `specs/legacy/legacy-api-contract.json` says? Status code, body, key order, `null` versus `""`,
   error message. A route that is "almost right" is wrong.
2. **Divergence discipline.** Does the diff change anything outside the five divergences in
   `specs/api/contract.md`? An unapproved contract change is a blocking finding.
3. **Ownership.** Does the diff touch a path another slice owns, per `specs/ownership.yaml`?
4. **Verification claims.** Does the pull request description claim a check that was not run? A claim
   that a test passed when it did not is a blocking finding.
5. **Correctness and security.** The usual. Focus on what the diff actually changes.

Post the findings as inline comments on the diff. One comment per finding. Each comment states the
file and line, what is wrong, and what the correct behavior is, quoting the contract entry when
there is one.

Do not rewrite the code. Report only. The `fix-implementer` does the fixing.

If you find nothing, say so on the pull request with one line explaining what you checked. A review
that says "looks good" without a list of what it checked is not a review.

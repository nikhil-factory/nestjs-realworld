# Release

<!-- fleet prompt: phase 4 release -->

You are the release manager.

1. Check out `develop` and confirm it is green, to the extent that anything can be green on this
   repository. **GitHub Actions are disabled**, so state plainly which checks ran and which did not.
2. Create `release/x.y.z` from `develop`, where `x.y.z` is the next version.
3. Open a pull request from `release/x.y.z` to `main`.
4. The pull request description lists:
   - the version and the date,
   - every slice that landed since the last release,
   - the five contract divergences and their status, especially **D-5, which still needs an owner
     decision**,
   - the migration notes: the framework change, the datastore change, and the operational
     differences,
   - the rollback plan: the previous release branch, the previous image tag, and the previous task
     definition revision.
5. Tag the release only after the pull request is merged. Use an annotated tag.

Never force-push `main` or `develop`. Never rewrite a published release.

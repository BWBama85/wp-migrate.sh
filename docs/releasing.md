# Releasing wp-migrate.sh

Followed by `/release` (the `Release:` line in `AGENTS.md`). A release is a `vX.Y.Z` tag on
`main` and a GitHub release that carries the built script, which is what users download.

1. **Version.** Choose it from what merged since the last `vX.Y.Z` tag: a patch for fixes, a minor
   version for new flags or adapters, a major one for a change that breaks existing usage.
2. **Prepare, through review.** On a branch from `main`:
   - set `VERSION="X.Y.Z"` in `src/header.sh` (never in `wp-migrate.sh`);
   - set `Current version: X.Y.Z` in `CLAUDE.md`;
   - in `CHANGELOG.md`, move the `[Unreleased]` entries under `## [X.Y.Z] - YYYY-MM-DD`;
   - run `make build`, then the project's check, and confirm `./wp-migrate.sh --version` prints the
     new version;
   - commit as `chore: release vX.Y.Z` and land it as `/release` lands any preparation.
3. **Tag** the merge commit of that pull request, as `/release` tags any release.
4. **Publish** from the tag, attaching both built files:

   ```bash
   gh release create vX.Y.Z --verify-tag --title "vX.Y.Z" --notes-file <changelog entry> \
     wp-migrate.sh wp-migrate.sh.sha256
   ```

   Run it from a checkout of the tagged commit, so the attached files are the ones the tag holds.
5. **Verify** that the release shows both assets, and that `wp-migrate.sh.sha256` matches the
   downloaded `wp-migrate.sh` (`shasum -a 256 -c wp-migrate.sh.sha256`).

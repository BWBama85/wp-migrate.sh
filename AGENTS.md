<!-- baseline:start -->
## Baseline

- Check: `make test && ./test-wp-migrate.sh && ./tests/integration/test-archive-detection.sh && ./tests/integration/test-zip-slip-protection.sh && ./tests/unit/test-plugin-filtering.sh && ./tests/unit/test-archive-type.sh`
- Versions: latest stable
- Merge: auto
- PR review: none
- Release: see docs/releasing.md

### Lessons

<!-- One line per lesson, twenty at most. "Review:" lines are for the reviewers. -->
- Edit `src/`, never `wp-migrate.sh`: run `make build` and commit the source, `wp-migrate.sh` and `wp-migrate.sh.sha256` together.
<!-- baseline:end -->

---
paths:
  - src/**/*.sh
---

# Bash Error Handling Rules

## Script-Level Error Handling

The script uses `set -euo pipefail` for strict error handling:
- `set -e` — Exit on any command failure
- `set -u` — Exit on undefined variable use
- `set -o pipefail` — Pipe fails if any command in the pipeline fails

## Function Error Strategy

| Context | Convention | Rationale |
|-|-|-|
| **Core utilities** (`core.sh`) | `err()` exits with status 1 | Fatal errors that should halt execution |
| **Validation functions** | Return 1 on failure | Callers decide whether to abort or continue |
| **Adapter functions** | Return 1 on failure, print to stderr | Detection failures are expected during format probing |
| **Main workflow** | Call `err()` for unrecoverable failures | Clear error messages before exit |

## Error Output

**Always send errors to stderr:**
```bash
# GOOD: Error to stderr
echo "ERROR: File not found: $path" >&2
return 1

# GOOD: Using the project's err() function for fatal errors
err "File not found: $path"  # Prints to stderr and exits 1
```

## Cleanup with Traps

The script has one `EXIT` handler, `exit_cleanup()` in `src/lib/functions.sh`, installed with
`trap 'exit_cleanup' EXIT`. A new `trap ... EXIT` replaces it, and with it the emergency database
restore, the maintenance-mode cleanup and the SSH cleanup. So do not add one: store a new temporary
path in a global and clean it up from `exit_cleanup()`, the way `ARCHIVE_EXTRACT_DIR` is removed on
success and kept, with its location logged, on failure.

## Command Failure Handling

```bash
# BAD: Silently ignoring failures
wp option get siteurl 2>/dev/null

# GOOD: Handle the failure explicitly
if ! site_url=$(wp option get siteurl 2>/dev/null); then
    err "Failed to retrieve site URL via WP-CLI"
fi

# GOOD: Use || for non-fatal fallbacks
cache_flush=$(wp cache flush 2>/dev/null) || log "Cache flush skipped (not available)"
```

## SSH Command Error Handling

The remote shell parses the command string again, so every value in it must be quoted for that
shell. Run WP-CLI through `wp_remote()` (or `wp_remote_full()`), which quotes the root and every
argument with `printf '%q'`; for any other remote command, quote each value the same way.

```bash
# BAD: dest_root is re-parsed remotely; a quote or `;` in it breaks or injects the command
ssh "$dest_host" "cd $dest_root && wp option get siteurl"

# GOOD: wp_remote() quotes the root and the arguments, and the failure is handled
if ! site_url=$(wp_remote "$dest_host" "$dest_root" option get siteurl); then
    err "Could not read the destination site URL"
fi

# GOOD: any other remote command: quote each value with printf %q
printf -v path_q '%q' "$path"
ssh_run "$dest_host" "test -d $path_q" || err "Missing on destination: $path"
```

## Maintenance Mode Safety

Failing to enable maintenance mode aborts the script (`|| err`), so a migration never runs on a
live site. Failing to disable it at the very end only logs a warning, because the migration itself
has finished and the user can deactivate it by hand. Keep both behaviours.

## DRY_RUN Safety

**All destructive operations MUST check the DRY_RUN flag:**
```bash
if [[ "$DRY_RUN" = true ]]; then
    log "[DRY-RUN] Would import database from $sql_file"
else
    wp db import "$sql_file" || err "Database import failed"
fi
```

## Error Messages

- Be specific: include the file, path, or command that failed
- Include the operation context: "Failed to export database" not just "Export failed"
- Suggest remediation when possible: "Run with --verbose for details"

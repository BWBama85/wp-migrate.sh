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

**Use traps for cleanup of temporary resources:**
```bash
# GOOD: Cleanup on exit, error, or interrupt
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

# GOOD: Cleanup on error only (preserve on success for debugging)
trap 'rm -rf "$tmp_dir"' ERR INT TERM
```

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

```bash
# BAD: No error handling on remote commands
ssh "$dest_host" "cd $dest_root && wp db export"

# GOOD: Check return code and capture output
if ! output=$(ssh "$dest_host" "cd '$dest_root' && wp db export" 2>&1); then
    err "Remote database export failed: $output"
fi
```

## Maintenance Mode Safety

Maintenance mode operations run under `set -e`. If enabling/disabling fails, the script aborts to prevent partial migrations. This is intentional — never suppress these errors.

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

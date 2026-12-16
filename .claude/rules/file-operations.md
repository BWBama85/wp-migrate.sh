---
paths:
  - src/lib/adapters/*.sh
  - src/lib/functions.sh
---

# File Operations Rules

## Path Traversal Prevention (CRITICAL)

The script handles user-supplied archive files, and extracts them only into a fresh `mktemp -d`
directory (`extract_archive_to_temp()`), never into the WordPress root. What it checks:

- **Before extraction**, `validate_archive_paths()` rejects every entry, symlinks included, whose
  name is absolute or contains a `..` component. It does not inspect where a symlink points.
- **After extraction**, each extracted path is resolved (`readlink -f`, then `realpath`); one that
  resolves outside the extraction directory deletes the directory and aborts. A path that resolves
  with neither is logged and skipped.

Neither check stops a write through a symlink that points outside the directory while the archive
is being extracted. New extraction code must not follow links out of the target directory, and
must keep both checks.

**Use a trailing slash for prefix matching:**
```bash
# BAD: /allowed/path matches /allowed/path-evil
[[ "$real_path" == "$allowed_dir"* ]]

# GOOD: Trailing slash prevents prefix matching
[[ "$real_path" == "$allowed_dir/"* ]]
```

## Temporary Directory Cleanup

Clean up through `exit_cleanup()`, never a new `trap ... EXIT` (see `error-handling.md`).

## Disk Space Validation

Archive mode needs three times the archive's size free before extracting. Use
`check_disk_space_for_archive()` rather than a new calculation.

## SQL Injection Prevention

**Validate table names before SQL operations:**
```bash
# GOOD: Only allow WordPress-pattern table names
if [[ ! "$table_name" =~ ^[a-zA-Z0-9_]+$ ]]; then
    err "Invalid table name: $table_name"
fi
```

## Archive Extraction Safety

- Always extract to a dedicated temporary directory, never directly to the WordPress root
- Validate archive integrity before extraction when possible
- Check for symlinks in extracted content that could point outside the extraction directory
- Use adapter-specific extraction with proper error handling

## Backup Verification

**Validate backups before destructive operations:**
```bash
# GOOD: Check backup exists, is non-empty, and is readable
if [[ ! -f "$backup_file" ]]; then
    err "Backup file not found: $backup_file"
fi
if [[ ! -s "$backup_file" ]]; then
    err "Backup file is empty: $backup_file"
fi
if [[ ! -r "$backup_file" ]]; then
    err "Backup file is not readable: $backup_file"
fi
```

## rsync Safety

```bash
# Project pattern: No --delete flag, no permission changes
rsync -avz --no-perms --no-owner --no-group \
    --exclude='object-cache.php' \
    "$source/" "$dest/"

# BAD: --delete removes unmatched files on destination
rsync -avz --delete "$source/" "$dest/"
```

## File Permission Checks

Before modifying files, verify write access:
```bash
if [[ ! -w "$wp_config" ]]; then
    err "Cannot write to wp-config.php: $wp_config"
fi
```

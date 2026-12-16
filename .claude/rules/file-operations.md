---
paths:
  - src/lib/adapters/*.sh
  - src/lib/functions.sh
---

# File Operations Rules

## Path Traversal Prevention (CRITICAL)

The script handles user-supplied archive files. All extraction and file operations must prevent path traversal attacks.

**Zip Slip Protection — validate all extracted paths:**
```bash
# GOOD: Verify extracted path stays within target directory
real_path=$(realpath "$extracted_file")
real_target=$(realpath "$target_dir")
if [[ "$real_path" != "$real_target"/* ]]; then
    err "Path traversal detected: $extracted_file"
fi
```

**Use trailing slash for prefix matching:**
```bash
# BAD: /allowed/path matches /allowed/path-evil
[[ "$real_path" == "$allowed_dir"* ]]

# GOOD: Trailing slash prevents prefix matching
[[ "$real_path" == "$allowed_dir/"* ]]
```

## Temporary Directory Cleanup

**Always clean up temporary directories:**
```bash
# GOOD: Create temp dir with cleanup trap
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

# GOOD: Preserve on failure for debugging (project pattern)
trap 'if [[ $? -ne 0 ]]; then log "Temp dir preserved for debugging: $tmp_dir"; fi' EXIT
```

## Disk Space Validation

**Check available space before extraction:**
```bash
# Project pattern: require 3x archive size
archive_size=$(stat -f%z "$archive_file" 2>/dev/null || stat -c%s "$archive_file")
required_space=$((archive_size * 3))
available_space=$(df -k "$target_dir" | awk 'NR==2 {print $4}')
if [[ $((available_space * 1024)) -lt $required_space ]]; then
    err "Insufficient disk space. Need $(human_size $required_space), have $(human_size $((available_space * 1024)))"
fi
```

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

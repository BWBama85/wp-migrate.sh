---
paths:
  - src/**/*.sh
  - tests/**/*.sh
---

# Bash Code Quality Rules

## ShellCheck Compliance (MANDATORY)

All code must be ShellCheck-clean. Common requirements:

- **Quote all variable expansions:** `"$variable"` not `$variable`
- **Use `[[ ]]` for tests**, not `[ ]`
- **Use `$(command)` for substitution**, not backticks
- **Declare local variables:** `local var="value"` in functions
- **Use `printf` over `echo`** for portable output with special characters
- **Array expansion:** `"${array[@]}"` not `${array[*]}` when iterating

## DRY (Don't Repeat Yourself) — MANDATORY

**Before writing new code:**

1. **SEARCH FIRST** — Check `src/lib/` for existing helpers
2. **Similar logic in multiple files** — Extract to `src/lib/core.sh`
3. **Similar logic in same file** — Extract to a helper function
4. **Hardcoded values used 2+ times** — Extract to variables in `src/header.sh`
5. **Same validation/security checks** — Centralize in one place

## Variable and Function Naming

- **Functions:** `snake_case` with descriptive verb prefix (`validate_url`, `detect_archive_type`)
- **Global variables:** `UPPER_SNAKE_CASE` (`DRY_RUN`, `VERBOSE`, `DEST_HOST`)
- **Local variables:** `lower_snake_case` with `local` keyword
- **Boolean flags:** Use `true`/`false` string values, not 0/1

## Quoting and Safety

```bash
# BAD: Word splitting and globbing
for file in $files; do

# GOOD: Proper quoting
for file in "${files[@]}"; do

# BAD: Unquoted variable in test
if [[ $var = value ]]; then

# GOOD: Quoted comparison
if [[ "$var" = "value" ]]; then

# BAD: Unquoted in command argument
cp $source $dest

# GOOD: Quoted paths handle spaces
cp "$source" "$dest"
```

## Conditional Patterns

```bash
# BAD: Verbose if/else for simple value mapping
if [[ "$type" = "duplicator" ]]; then
    handler="extract_duplicator"
elif [[ "$type" = "jetpack" ]]; then
    handler="extract_jetpack"
fi

# GOOD: Use case statement for value mapping
case "$type" in
    duplicator) handler="extract_duplicator" ;;
    jetpack)    handler="extract_jetpack" ;;
    *)          err "Unknown type: $type" ;;
esac
```

## Function Design

- Functions should do one thing well
- Use `local` for all function-scoped variables
- Return meaningful exit codes (0 = success, 1 = failure)
- Use `|| return 1` for error propagation, not `set -e` inside functions
- Print errors to stderr: `echo "Error: ..." >&2`

## Remove Unused Variables

Don't declare or increment variables that are never read. If a counter is only used for a final message, use array length instead.

## Verify Command Availability

Before using external commands, check they exist:
```bash
command -v wp >/dev/null 2>&1 || err "wp-cli is required but not installed"
```

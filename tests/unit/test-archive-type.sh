#!/usr/bin/env bash
# shellcheck disable=SC2329
# SC2329: file() is invoked indirectly by the sourced adapter_base_get_archive_type()
set -Eeuo pipefail

# -------------------------------------------------------------------
# Unit Tests: archive type detection (adapter_base_get_archive_type)
# -------------------------------------------------------------------
# Feeds the descriptions that different versions of file(1) print and
# checks the archive type each is classified as. Covers Issue #133.
# -------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

# shellcheck source=../../src/header.sh
source "$PROJECT_ROOT/src/header.sh"
# shellcheck source=../../src/lib/core.sh
source "$PROJECT_ROOT/src/lib/core.sh"
# shellcheck source=../../src/lib/adapters/base.sh
source "$PROJECT_ROOT/src/lib/adapters/base.sh"

# Stub file(1): print the description under test.
FILE_DESCRIPTION=""
file() { printf '%s\n' "$FILE_DESCRIPTION"; }

check() {
  local expected="$1" description="$2" actual
  FILE_DESCRIPTION="$description"
  actual=$(adapter_base_get_archive_type "unused")
  ((TESTS_RUN++)) || true
  if [[ "$actual" == "$expected" ]]; then
    ((TESTS_PASSED++)) || true
    printf "${GREEN}✓${NC} %s -> %s\n" "${description:0:60}" "$actual"
  else
    ((TESTS_FAILED++)) || true
    printf "${RED}✗${NC} %s\n  Error: expected %s, got %s\n" "$description" "$expected" "$actual"
  fi
}

# file 5.41
check zip "Zip archive data, at least v1.0 to extract, compression method=store"
check zip "Zip archive data, at least v2.0 to extract, compression method=deflate"
# file 5.46 and later
check zip "Zip archive data, made by v3.0 UNIX, extract using at least v1.0, last modified Oct 20 2025 14:15:40, uncompressed size 0, method=store"
check tar.gz "gzip compressed data, last modified: Mon Oct 20 19:17:32 2025, from Unix, original size modulo 2^32 20480"
check tar "POSIX tar archive (GNU)"
check unknown "ASCII text"

printf "\nTest Summary: %d run, %d passed, %d failed\n" "$TESTS_RUN" "$TESTS_PASSED" "$TESTS_FAILED"
[[ "$TESTS_FAILED" -eq 0 ]]

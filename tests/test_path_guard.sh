#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SCRIPT="$ROOT/path_guard.sh"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

fail() {
  printf 'test failed: %s\n' "$1" >&2
  exit 1
}

assert_eq() {
  local expected=$1
  local actual=$2
  local label=$3
  if [[ "$expected" != "$actual" ]]; then
    fail "$label: expected [$expected], got [$actual]"
  fi
}

mkdir -p "$TMPDIR/real"

output=$(bash "$SCRIPT" --path "/usr/bin:/bin:/usr/bin" --no-warn)
assert_eq "/usr/bin:/bin" "$output" "dedupe"

output=$(bash "$SCRIPT" --path "/usr/bin:/usr/bin" --no-warn --keep-duplicates)
assert_eq "/usr/bin:/usr/bin" "$output" "keep duplicates"

set +e
output=$(bash "$SCRIPT" --path "$TMPDIR/real:$TMPDIR/missing" 2>"$TMPDIR/err")
status=$?
set -e
assert_eq "$TMPDIR/real:$TMPDIR/missing" "$output" "missing output"
if [[ "$status" -ne 1 ]]; then
  fail "missing status: expected 1, got $status"
fi
if ! grep -q "missing directory: $TMPDIR/missing" "$TMPDIR/err"; then
  fail "missing warning"
fi

set +e
output=$(bash "$SCRIPT" --path "$TMPDIR/real:$TMPDIR/missing" --no-warn)
status=$?
set -e
assert_eq "$TMPDIR/real:$TMPDIR/missing" "$output" "no-warn output"
if [[ "$status" -ne 0 ]]; then
  fail "no-warn status: expected 0, got $status"
fi

cat >"$TMPDIR/config.json" <<'JSON'
{"dedupe": true, "warn_missing": true, "max_report": 1}
JSON
set +e
bash "$SCRIPT" --config "$TMPDIR/config.json" --path "$TMPDIR/a:$TMPDIR/b" >"$TMPDIR/out" 2>"$TMPDIR/err"
status=$?
set -e
if [[ "$status" -ne 1 ]]; then
  fail "config status: expected 1, got $status"
fi
warning_count=$(grep -c 'missing directory:' "$TMPDIR/err" || true)
assert_eq "1" "$warning_count" "config warning count"
if ! grep -q "additional missing directories suppressed" "$TMPDIR/err"; then
  fail "suppressed warning"
fi

printf 'all path guard tests passed\n'

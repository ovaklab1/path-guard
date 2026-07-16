#!/usr/bin/env bash
set -u

PROG=${0##*/}
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CONFIG=${PATH_GUARD_CONFIG:-"$SCRIPT_DIR/config/path_guard.json"}
INPUT_PATH=${PATH-}
DEDUPE=1
WARN_MISSING=1
MAX_REPORT=5
CLI_DEDUPE=""
CLI_WARN=""

usage() {
  cat <<'USAGE'
Usage: path_guard.sh [options]

Deduplicate PATH entries and warn about missing directories.

Options:
  -c, --config FILE      Read JSON configuration from FILE
  -p, --path VALUE       Inspect VALUE instead of the current PATH
      --no-warn          Suppress missing-directory warnings
      --keep-duplicates  Preserve duplicate entries
  -h, --help             Show this help

Exit status:
  0  clean PATH or warnings disabled
  1  missing directories reported
  2  invalid arguments or configuration
USAGE
}

load_config() {
  [[ -f "$CONFIG" ]] || return 0
  command -v python3 >/dev/null 2>&1 || {
    printf '%s: python3 is required to read %s\n' "$PROG" "$CONFIG" >&2
    return 2
  }

  local values
  values=$(python3 - "$CONFIG" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)

print(int(bool(data.get("dedupe", True))))
print(int(bool(data.get("warn_missing", True))))
print(int(data.get("max_report", 5)))
PY
) || {
    printf '%s: invalid config: %s\n' "$PROG" "$CONFIG" >&2
    return 2
  }

  local dedupe warn max
  {
    read -r dedupe
    read -r warn
    read -r max
  } <<< "$values"

  if [[ ! "$max" =~ ^[0-9]+$ ]]; then
    printf '%s: max_report must be a non-negative integer\n' "$PROG" >&2
    return 2
  fi

  DEDUPE=$dedupe
  WARN_MISSING=$warn
  MAX_REPORT=$max
}

normalize_path() {
  local input=$1
  local output=""
  local entry
  local missing=0
  local reported=0
  local -A seen=()
  local -a entries=()

  IFS=':' read -r -a entries <<< "$input"
  for entry in "${entries[@]}"; do
    if [[ -z "$entry" ]]; then
      entry="."
    fi
    if [[ "$DEDUPE" -eq 1 && -n "${seen[$entry]+x}" ]]; then
      continue
    fi
    seen["$entry"]=1

    if [[ "$WARN_MISSING" -eq 1 && ! -d "$entry" ]]; then
      missing=1
      if (( reported < MAX_REPORT )); then
        printf 'path_guard: missing directory: %s\n' "$entry" >&2
        reported=$((reported + 1))
      fi
    fi

    if [[ -z "$output" ]]; then
      output=$entry
    else
      output="$output:$entry"
    fi
  done

  if [[ "$missing" -eq 1 && "$reported" -ge "$MAX_REPORT" && "$WARN_MISSING" -eq 1 ]]; then
    printf 'path_guard: additional missing directories suppressed\n' >&2
  fi

  printf '%s\n' "$output"
  return "$missing"
}

main() {
  while (($#)); do
    case "$1" in
      -c|--config)
        if (($# < 2)); then
          printf '%s: %s requires a file\n' "$PROG" "$1" >&2
          return 2
        fi
        CONFIG=$2
        shift 2
        ;;
      -p|--path)
        if (($# < 2)); then
          printf '%s: %s requires a value\n' "$PROG" "$1" >&2
          return 2
        fi
        INPUT_PATH=$2
        shift 2
        ;;
      --no-warn)
        CLI_WARN=0
        shift
        ;;
      --keep-duplicates)
        CLI_DEDUPE=0
        shift
        ;;
      -h|--help)
        usage
        return 0
        ;;
      *)
        printf '%s: unknown option: %s\n' "$PROG" "$1" >&2
        usage >&2
        return 2
        ;;
    esac
  done

  load_config || return 2
  if [[ -n "$CLI_WARN" ]]; then
    WARN_MISSING=$CLI_WARN
  fi
  if [[ -n "$CLI_DEDUPE" ]]; then
    DEDUPE=$CLI_DEDUPE
  fi

  local clean status
  clean=$(normalize_path "$INPUT_PATH")
  status=$?
  printf '%s\n' "$clean"
  return "$status"
}

main "$@"
exit $?

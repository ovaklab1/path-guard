# shellcheck shell=bash

# PATH Guard entry for ~/.profile
PATH_GUARD_BIN="${HOME}/.local/bin/path_guard.sh"
if [ -x "$PATH_GUARD_BIN" ]; then
  PATH_GUARD_CONFIG="${PATH_GUARD_CONFIG:-${HOME}/.config/path-guard/config.json}"
  export PATH_GUARD_CONFIG
  PATH="$("$PATH_GUARD_BIN" --path "$PATH")"
  export PATH
fi

#!/usr/bin/env bash
set -euo pipefail

umask 077

APP_NAME="${CODEX_APP_NAME:-Codex}"
SWITCHER_HOME="${SWITCHER_HOME:-$HOME/Library/Application Support/CodexSwitcher}"
PROFILES_DIR="$SWITCHER_HOME/profiles"
ACTIVE_FILE="$SWITCHER_HOME/active-profile"
LOCK_DIR="$SWITCHER_HOME/.lock"

CODEX_AUTH_FILE="${CODEX_AUTH_FILE:-$HOME/.codex/auth.json}"
CODEX_APP_SUPPORT="${CODEX_APP_SUPPORT:-$HOME/Library/Application Support/Codex}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -d "$SCRIPT_DIR/lib" ]]; then
  source "$SCRIPT_DIR/lib/common.sh"
  source "$SCRIPT_DIR/lib/sync.sh"
  source "$SCRIPT_DIR/lib/commands.sh"
  source "$SCRIPT_DIR/lib/import-export.sh"
else
  source "$SCRIPT_DIR/common.sh"
  source "$SCRIPT_DIR/sync.sh"
  source "$SCRIPT_DIR/commands.sh"
  source "$SCRIPT_DIR/import-export.sh"
fi

usage() {
  cat <<'USAGE'
CodexSwitcher

Usage:
  codex-account-switcher.sh capture <profile>
  codex-account-switcher.sh import-home <profile> <codex-home>
  codex-account-switcher.sh save-auth <profile>
  codex-account-switcher.sh switch <profile> [--no-open]
  codex-account-switcher.sh list [--plain]
  codex-account-switcher.sh active
  codex-account-switcher.sh rename <old-profile> <new-profile>
  codex-account-switcher.sh import-auth <profile> <auth-json>
  codex-account-switcher.sh export-profile <profile> <zip-path>
  codex-account-switcher.sh delete <profile>
  codex-account-switcher.sh open-folder

Environment overrides:
  SWITCHER_HOME       Profile storage directory
  CODEX_AUTH_FILE     Codex CLI auth file, default ~/.codex/auth.json
  CODEX_APP_SUPPORT   Codex Desktop state directory, default ~/Library/Application Support/Codex
  CODEX_APP_NAME      macOS app name, default Codex
USAGE
}

main() {
  local command="${1:-}"
  shift || true

  case "$command" in
    capture) cmd_capture "$@" ;;
    import-home) cmd_import_home "$@" ;;
    save-auth) cmd_save_auth "$@" ;;
    switch) cmd_switch "$@" ;;
    list) cmd_list "$@" ;;
    active) cmd_active ;;
    rename) cmd_rename "$@" ;;
    import-auth) cmd_import_auth "$@" ;;
    export-profile) cmd_export_profile "$@" ;;
    delete) cmd_delete "$@" ;;
    open-folder) cmd_open_folder ;;
    -h|--help|help|"") usage ;;
    *) fail "unknown command: $command" ;;
  esac
}

main "$@"

cmd_import_auth() {
  local name="${1:-}"
  local auth_json="${2:-}"
  validate_profile_name "$name"
  [[ -n "$auth_json" ]] || fail "auth.json path is required"
  [[ -s "$auth_json" ]] || fail "auth.json file is missing or empty"
  with_lock

  local dir
  dir="$(profile_dir "$name")"
  [[ ! -e "$dir" ]] || fail "profile '$name' already exists"

  mkdir -p "$dir/auth" "$dir/app-support"
  cp -p "$auth_json" "$(profile_auth_file "$name")"
  chmod 600 "$(profile_auth_file "$name")" 2>/dev/null || true

  {
    printf 'name=%s\n' "$name"
    printf 'captured_at=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf 'auth_file=%s\n' "$auth_json"
    printf 'app_support=%s\n' "$CODEX_APP_SUPPORT"
    printf 'imported_auth_only=true\n'
  } > "$dir/profile.env"

  log "imported auth.json as profile '$name'"
}

cmd_import_home() {
  local name="${1:-}"
  local codex_home="${2:-}"
  validate_profile_name "$name"
  [[ -n "$codex_home" ]] || fail "Codex home path is required"
  [[ -s "$codex_home/auth.json" ]] || fail "Codex home auth.json is missing or empty"
  with_lock

  local dir
  dir="$(profile_dir "$name")"
  [[ ! -e "$dir" ]] || fail "profile '$name' already exists"

  mkdir -p "$dir/auth" "$dir/app-support"
  cp -p "$codex_home/auth.json" "$(profile_auth_file "$name")"
  chmod 600 "$(profile_auth_file "$name")" 2>/dev/null || true

  {
    printf 'name=%s\n' "$name"
    printf 'captured_at=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf 'auth_file=%s\n' "$codex_home/auth.json"
    printf 'app_support=%s\n' "$codex_home"
    printf 'managed_codex_home=%s\n' "$codex_home"
    printf 'imported_from_managed_login=true\n'
  } > "$dir/profile.env"

  log "added Codex account as profile '$name'"
}

cmd_export_profile() {
  local name="${1:-}"
  local zip_path="${2:-}"
  validate_profile_name "$name"
  [[ -n "$zip_path" ]] || fail "zip path is required"
  ensure_store

  local dir
  dir="$(profile_dir "$name")"
  [[ -d "$dir" ]] || fail "profile '$name' does not exist"

  mkdir -p "$(dirname "$zip_path")"
  rm -f "$zip_path"
  /usr/bin/ditto -c -k --sequesterRsrc --keepParent "$dir" "$zip_path"
  chmod 600 "$zip_path" 2>/dev/null || true
  log "exported profile '$name' to '$zip_path'"
}

cmd_delete() {
  local name="${1:-}"
  validate_profile_name "$name"
  with_lock

  local dir
  dir="$(profile_dir "$name")"
  [[ -d "$dir" ]] || fail "profile '$name' does not exist"

  local active
  active="$(active_profile || true)"
  if [[ "$active" == "$name" ]]; then
    fail "cannot delete the active profile; switch to another profile first"
  fi

  rm -rf "$dir"
  log "deleted profile '$name'"
}

cmd_open_folder() {
  ensure_store
  /usr/bin/open "$SWITCHER_HOME"
}

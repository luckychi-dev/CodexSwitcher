cmd_capture() {
  local name="${1:-}"
  validate_profile_name "$name"
  with_lock
  log "quitting $APP_NAME before capture"
  quit_codex
  capture_into_profile "$name"
  printf '%s\n' "$name" > "$ACTIVE_FILE"
  log "captured current Codex state as '$name'"
}

cmd_save_auth() {
  local name="${1:-}"
  validate_profile_name "$name"
  with_lock
  save_auth_into_profile "$name"
  printf '%s\n' "$name" > "$ACTIVE_FILE"
  log "saved current Codex auth token into '$name'"
}

cmd_switch() {
  local name="${1:-}"
  local no_open="${2:-}"
  validate_profile_name "$name"
  [[ "$no_open" == "" || "$no_open" == "--no-open" ]] || fail "unknown option: $no_open"

  with_lock

  local current
  current="$(active_profile || true)"
  if [[ -z "$current" ]]; then
    fail "no active profile is recorded; run 'capture <profile>' for the current account first"
  fi
  validate_profile_name "$current"

  log "quitting $APP_NAME"
  quit_codex

  if [[ "$current" != "$name" ]]; then
    log "saving current Codex state into '$current'"
    capture_into_profile "$current"
  fi

  log "switching to '$name'"
  restore_profile "$name"
  printf '%s\n' "$name" > "$ACTIVE_FILE"

  if [[ "$no_open" != "--no-open" ]]; then
    log "opening $APP_NAME"
    /usr/bin/open -a "$APP_NAME" >/dev/null 2>&1 || log "warning: could not open $APP_NAME"
  fi
}

cmd_list() {
  local plain="${1:-}"
  [[ "$plain" == "" || "$plain" == "--plain" ]] || fail "unknown option: $plain"
  ensure_store
  local active
  active="$(active_profile || true)"

  find "$PROFILES_DIR" -mindepth 1 -maxdepth 1 -type d -print 2>/dev/null | sort | while IFS= read -r dir; do
    local name
    name="$(basename "$dir")"
    if [[ "$plain" == "--plain" ]]; then
      printf '%s\n' "$name"
    elif [[ "$name" == "$active" ]]; then
      printf '* %s\n' "$name"
    else
      printf '  %s\n' "$name"
    fi
  done
}

cmd_active() {
  active_profile || true
}

cmd_rename() {
  local old_name="${1:-}"
  local new_name="${2:-}"
  validate_profile_name "$old_name"
  validate_profile_name "$new_name"
  with_lock

  local old_dir new_dir
  old_dir="$(profile_dir "$old_name")"
  new_dir="$(profile_dir "$new_name")"

  [[ -d "$old_dir" ]] || fail "profile '$old_name' does not exist"
  [[ ! -e "$new_dir" ]] || fail "profile '$new_name' already exists"

  mv "$old_dir" "$new_dir"
  {
    printf 'name=%s\n' "$new_name"
    if [[ -f "$new_dir/profile.env" ]]; then
      grep -v '^name=' "$new_dir/profile.env" || true
    fi
  } > "$new_dir/profile.env.tmp"
  mv "$new_dir/profile.env.tmp" "$new_dir/profile.env"

  local active
  active="$(active_profile || true)"
  if [[ "$active" == "$old_name" ]]; then
    printf '%s\n' "$new_name" > "$ACTIVE_FILE"
  fi

  log "renamed profile '$old_name' to '$new_name'"
}

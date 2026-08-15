copy_file_if_present() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -f "$src" ]]; then
    cp -p "$src" "$dst"
    chmod 600 "$dst" 2>/dev/null || true
  else
    rm -f "$dst"
  fi
}

assert_safe_sync_target() {
  local dst="$1"
  case "$dst" in
    ""|"/"|"$HOME"|"$HOME/"|"$HOME/Library"|"$HOME/Library/Application Support")
      fail "refusing to sync into unsafe target: $dst"
      ;;
  esac
}

sync_dir_if_present() {
  local src="$1"
  local dst="$2"
  assert_safe_sync_target "$dst"

  if [[ -d "$src" && -d "$dst" ]]; then
    local src_real dst_real
    src_real="$(cd "$src" && pwd -P)"
    dst_real="$(cd "$dst" && pwd -P)"
    [[ "$src_real" != "$dst_real" ]] || fail "refusing to sync a directory onto itself: $src"
  fi

  mkdir -p "$(dirname "$dst")"
  if [[ ! -d "$src" ]]; then
    rm -rf "$dst"
    return 0
  fi

  mkdir -p "$dst"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a --checksum --delete \
      --exclude 'Cache/' \
      --exclude 'Code Cache/' \
      --exclude 'Crashpad/' \
      --exclude 'DawnGraphiteCache/' \
      --exclude 'DawnWebGPUCache/' \
      --exclude 'GPUCache/' \
      "$src"/ "$dst"/
  else
    local tmp="$dst.tmp.$$"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    cp -pR "$src"/. "$tmp"/
    rm -rf "$dst"
    mv "$tmp" "$dst"
  fi
}

capture_into_profile() {
  local name="$1"
  validate_profile_name "$name"
  ensure_store

  local dir
  dir="$(profile_dir "$name")"
  local existing_alias
  existing_alias="$(profile_env_value "$name" "local_alias")"
  mkdir -p "$dir/auth" "$dir/app-support"

  copy_file_if_present "$CODEX_AUTH_FILE" "$(profile_auth_file "$name")"
  sync_dir_if_present "$CODEX_APP_SUPPORT" "$(profile_app_support_dir "$name")"

  {
    printf 'name=%s\n' "$name"
    printf 'captured_at=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf 'auth_file=%s\n' "$CODEX_AUTH_FILE"
    printf 'app_support=%s\n' "$CODEX_APP_SUPPORT"
    if [[ -n "$existing_alias" ]]; then
      printf 'local_alias=%s\n' "$existing_alias"
    fi
  } > "$dir/profile.env"
}

save_auth_into_profile() {
  local name="$1"
  validate_profile_name "$name"
  ensure_store

  [[ -d "$(profile_dir "$name")" ]] || fail "profile '$name' does not exist"
  [[ -s "$CODEX_AUTH_FILE" ]] || fail "current Codex auth file is missing or empty"

  copy_file_if_present "$CODEX_AUTH_FILE" "$(profile_auth_file "$name")"
  {
    if [[ -f "$(profile_dir "$name")/profile.env" ]]; then
      grep -v '^auth_saved_at=' "$(profile_dir "$name")/profile.env" || true
    else
      printf 'name=%s\n' "$name"
    fi
    printf 'auth_saved_at=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  } > "$(profile_dir "$name")/profile.env.tmp"
  mv "$(profile_dir "$name")/profile.env.tmp" "$(profile_dir "$name")/profile.env"
}

restore_profile() {
  local name="$1"
  local auth_src app_src
  auth_src="$(profile_auth_file "$name")"
  app_src="$(profile_app_support_dir "$name")"

  [[ -d "$(profile_dir "$name")" ]] || fail "profile '$name' does not exist"
  [[ -f "$auth_src" ]] || fail "profile '$name' has no auth.json; capture it after logging in"

  mkdir -p "$(dirname "$CODEX_AUTH_FILE")"
  cp -p "$auth_src" "$CODEX_AUTH_FILE"
  chmod 600 "$CODEX_AUTH_FILE" 2>/dev/null || true

  if [[ -d "$app_src" ]]; then
    sync_dir_if_present "$app_src" "$CODEX_APP_SUPPORT"
  else
    log "warning: profile '$name' has no Codex Desktop state; only auth.json was restored"
  fi
}

quit_codex() {
  /usr/bin/osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
  for _ in {1..40}; do
    if ! pgrep -x "$APP_NAME" >/dev/null 2>&1; then
      return 0
    fi
    sleep 0.25
  done
  log "warning: $APP_NAME is still running; continuing anyway"
}

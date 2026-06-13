#!/usr/bin/env bash
set -u

# AI CLI Installer
# One-click installer/updater for:
# - OpenAI Codex CLI: @openai/codex
# - Claude Code: @anthropic-ai/claude-code
# - cc-switch CLI: @hobeeliu/cc-switch
#
# Supported: macOS / Linux / WSL
# Recommendation: run as a normal user, not with sudo.

NODE_MAJOR_LTS="${NODE_MAJOR_LTS:-24}"
NPM_REGISTRY_OFFICIAL="${NPM_REGISTRY_OFFICIAL:-https://registry.npmjs.org}"
NPM_REGISTRY_CHINA="${NPM_REGISTRY_CHINA:-https://registry.npmmirror.com}"
NODE_MIRROR_OFFICIAL="${NODE_MIRROR_OFFICIAL:-https://nodejs.org/dist}"
NODE_MIRROR_CHINA="${NODE_MIRROR_CHINA:-https://npmmirror.com/mirrors/node}"
NODE_INSTALL_DIR="${NODE_INSTALL_DIR:-$HOME/.local/nodejs}"
NPM_GLOBAL_PREFIX="${NPM_GLOBAL_PREFIX:-$HOME/.npm-global}"
SOURCE_MODE="${SOURCE_MODE:-auto}"  # auto | official | china

if [ -t 1 ]; then
  BOLD="\033[1m"; RED="\033[31m"; GREEN="\033[32m"; YELLOW="\033[33m"; BLUE="\033[34m"; RESET="\033[0m"
else
  BOLD=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; RESET=""
fi

say() { printf "%b\n" "$*"; }
hr() { printf '%*s\n' "${COLUMNS:-80}" '' | tr ' ' '-'; }
has_cmd() { command -v "$1" >/dev/null 2>&1; }

pkg_encode() {
  # npm registry URL path for scoped packages: @scope%2fname
  printf '%s' "$1" | sed 's#/#%2f#g'
}

curl_get() {
  curl -fsSL --compressed --connect-timeout 8 --max-time 30 "$1" 2>/dev/null
}

require_curl() {
  if ! has_cmd curl; then
    say "${RED}缺少 curl，请先安装 curl 后重试。${RESET}"
    say "Debian/Ubuntu: sudo apt-get update && sudo apt-get install -y curl ca-certificates"
    say "CentOS/RHEL:   sudo yum install -y curl ca-certificates"
    say "macOS:         系统通常自带 curl"
    return 1
  fi
}

registry_latest() {
  # Usage: registry_latest PACKAGE REGISTRY_URL
  local pkg="$1" reg="${2%/}" encoded json ver
  encoded="$(pkg_encode "$pkg")"
  json="$(curl_get "$reg/$encoded/latest" || true)"
  ver="$(printf '%s' "$json" | tr -d '\n' | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  [ -n "$ver" ] && printf '%s\n' "$ver"
}

command_version() {
  local cmd="$1" out
  if has_cmd "$cmd"; then
    out="$($cmd --version 2>/dev/null | head -n 1 || true)"
    [ -n "$out" ] && printf '%s\n' "$out" || printf 'installed, but --version is unavailable\n'
  fi
}

npm_pkg_version() {
  local pkg="$1"
  has_cmd npm || return 0
  has_cmd node || return 0
  npm ls -g "$pkg" --depth=0 --json 2>/dev/null | node -e '
let s = "";
process.stdin.on("data", d => s += d);
process.stdin.on("end", () => {
  try {
    const pkg = process.argv[1];
    const j = JSON.parse(s || "{}");
    const v = j.dependencies && j.dependencies[pkg] && j.dependencies[pkg].version;
    if (v) console.log(v);
  } catch (_) {}
});' "$pkg"
}

node_major() {
  has_cmd node || return 1
  node -p 'Number(process.versions.node.split(".")[0])' 2>/dev/null
}

node_ok() {
  local major
  major="$(node_major 2>/dev/null || true)"
  [ -n "$major" ] && [ "$major" -ge 18 ] && has_cmd npm
}

choose_node_mirror() {
  case "$SOURCE_MODE" in
    official) printf '%s\n' "$NODE_MIRROR_OFFICIAL" ;;
    china) printf '%s\n' "$NODE_MIRROR_CHINA" ;;
    *)
      if curl_get "$NODE_MIRROR_OFFICIAL/index.json" >/dev/null; then
        printf '%s\n' "$NODE_MIRROR_OFFICIAL"
      else
        printf '%s\n' "$NODE_MIRROR_CHINA"
      fi
      ;;
  esac
}

choose_npm_registry() {
  local pkg="$1"
  case "$SOURCE_MODE" in
    official) printf '%s\n' "$NPM_REGISTRY_OFFICIAL" ;;
    china) printf '%s\n' "$NPM_REGISTRY_CHINA" ;;
    *)
      if [ -n "$(registry_latest "$pkg" "$NPM_REGISTRY_OFFICIAL")" ]; then
        printf '%s\n' "$NPM_REGISTRY_OFFICIAL"
      else
        printf '%s\n' "$NPM_REGISTRY_CHINA"
      fi
      ;;
  esac
}

platform_name() {
  local os arch
  os="$(uname -s)"
  arch="$(uname -m)"
  case "$os:$arch" in
    Linux:x86_64|Linux:amd64) echo "linux-x64" ;;
    Linux:aarch64|Linux:arm64) echo "linux-arm64" ;;
    Darwin:x86_64) echo "darwin-x64" ;;
    Darwin:arm64|Darwin:aarch64) echo "darwin-arm64" ;;
    *) return 1 ;;
  esac
}

latest_node_version() {
  local mirror="$1" json ver
  json="$(curl_get "${mirror%/}/index.json" || true)"
  ver="$(printf '%s' "$json" | grep -o "\"version\":\"v${NODE_MAJOR_LTS}\.[^\"]*\"" | head -n 1 | cut -d '"' -f 4)"
  [ -n "$ver" ] && printf '%s\n' "$ver"
}

append_path_once() {
  local rc="$1" line="$2"
  [ -f "$rc" ] || touch "$rc" 2>/dev/null || return 0
  grep -Fqs "$line" "$rc" 2>/dev/null || printf '\n%s\n' "$line" >> "$rc"
}

persist_paths() {
  local rc_line1 rc_line2 shell_name rc
  rc_line1="export PATH=\"$NODE_INSTALL_DIR/current/bin:\$PATH\""
  rc_line2="export PATH=\"$NPM_GLOBAL_PREFIX/bin:\$PATH\""

  shell_name="$(basename "${SHELL:-bash}")"
  case "$shell_name" in
    zsh) rc="$HOME/.zshrc" ;;
    fish) rc="" ;;
    *) rc="$HOME/.bashrc" ;;
  esac

  if [ -n "${rc:-}" ]; then
    append_path_once "$rc" "# Added by ai-cli-installer"
    append_path_once "$rc" "$rc_line1"
    append_path_once "$rc" "$rc_line2"
    say "${GREEN}PATH written to $rc${RESET}"
  else
    say "${YELLOW}Fish shell detected. Please add this manually:${RESET}"
    say "set -gx PATH $NODE_INSTALL_DIR/current/bin $NPM_GLOBAL_PREFIX/bin \$PATH"
  fi
}

install_node_lts() {
  local mirror platform version tmp file url extracted
  require_curl || return 1

  mirror="$(choose_node_mirror)"
  platform="$(platform_name || true)"
  if [ -z "$platform" ]; then
    say "${RED}Unsupported system/architecture: $(uname -s) $(uname -m)${RESET}"
    return 1
  fi

  version="$(latest_node_version "$mirror" || true)"
  if [ -z "$version" ]; then
    say "${RED}Could not fetch the latest Node.js v$NODE_MAJOR_LTS from $mirror.${RESET}"
    say "Try switching source mode to official/china and retry."
    return 1
  fi

  say "${BLUE}Installing Node.js $version ($platform) from $mirror${RESET}"
  tmp="$(mktemp -d)"
  file="node-${version}-${platform}.tar.xz"
  url="${mirror%/}/${version}/${file}"

  if ! curl -fL --connect-timeout 10 --max-time 300 "$url" -o "$tmp/$file"; then
    say "${RED}Download failed: $url${RESET}"
    rm -rf "$tmp"
    return 1
  fi

  mkdir -p "$NODE_INSTALL_DIR"
  if ! tar -xf "$tmp/$file" -C "$NODE_INSTALL_DIR"; then
    say "${RED}Extract failed. Make sure tar supports .xz. On Debian/Ubuntu: sudo apt-get install -y xz-utils${RESET}"
    rm -rf "$tmp"
    return 1
  fi

  extracted="$NODE_INSTALL_DIR/node-${version}-${platform}"
  ln -sfn "$extracted" "$NODE_INSTALL_DIR/current"
  export PATH="$NODE_INSTALL_DIR/current/bin:$NPM_GLOBAL_PREFIX/bin:$PATH"
  persist_paths
  rm -rf "$tmp"

  say "${GREEN}Node.js installed: $(node -v), npm: $(npm -v)${RESET}"
}

ensure_node() {
  if node_ok; then
    return 0
  fi

  if has_cmd node; then
    say "${YELLOW}Detected Node.js $(node -v 2>/dev/null), but Node.js >= 18 and npm are required.${RESET}"
  else
    say "${YELLOW}Node.js / npm not found. These npm-based CLI tools require Node.js.${RESET}"
  fi

  printf "Install Node.js v%s LTS into the current user directory? [Y/n] " "$NODE_MAJOR_LTS"
  read -r yn
  case "${yn:-Y}" in
    y|Y|yes|YES) install_node_lts ;;
    *) say "${RED}Node.js installation canceled.${RESET}"; return 1 ;;
  esac
}

ensure_npm_prefix() {
  mkdir -p "$NPM_GLOBAL_PREFIX/bin"
  npm config set prefix "$NPM_GLOBAL_PREFIX" >/dev/null
  export PATH="$NPM_GLOBAL_PREFIX/bin:$PATH"
  persist_paths
}

tool_meta() {
  case "$1" in
    codex) echo "Codex CLI|@openai/codex|codex" ;;
    claude) echo "Claude Code|@anthropic-ai/claude-code|claude" ;;
    ccswitch) echo "cc-switch CLI|@hobeeliu/cc-switch|cc-switch" ;;
    *) return 1 ;;
  esac
}

show_one_status() {
  local key="$1" meta name pkg cmd npmver cmdver off cn note
  meta="$(tool_meta "$key")"
  IFS='|' read -r name pkg cmd <<EOF_META
$meta
EOF_META

  npmver="$(npm_pkg_version "$pkg" | head -n 1 || true)"
  cmdver="$(command_version "$cmd" | head -n 1 || true)"
  off="$(registry_latest "$pkg" "$NPM_REGISTRY_OFFICIAL" || true)"
  cn="$(registry_latest "$pkg" "$NPM_REGISTRY_CHINA" || true)"
  note=""

  if [ -n "$off" ] && [ -n "$cn" ] && [ "$off" != "$cn" ]; then
    note=" ${YELLOW}⚠ mirror latest differs: official $off / mirror $cn${RESET}"
  fi

  printf "%-16s " "$name"
  if [ -n "$npmver" ]; then
    printf "local npm: %-12s " "$npmver"
  elif [ -n "$cmdver" ]; then
    printf "local cmd: %-18s " "$cmdver"
  else
    printf "%-28s " "local: not installed"
  fi
  printf "latest(official): %-12s latest(mirror): %-12s%b\n" "${off:-unreachable}" "${cn:-unreachable}" "$note"
}

show_status() {
  hr
  say "${BOLD}AI CLI Installer${RESET}  source mode: ${BOLD}$SOURCE_MODE${RESET}"
  if has_cmd node; then
    say "Node: $(node -v 2>/dev/null)  npm: $(npm -v 2>/dev/null || echo not found)"
  else
    say "Node: not found  npm: not found"
  fi
  say "npm global prefix: ${NPM_GLOBAL_PREFIX}"
  hr
  show_one_status codex
  show_one_status claude
  show_one_status ccswitch
  hr
}

install_or_update() {
  local key="$1" meta name pkg cmd reg latest
  meta="$(tool_meta "$key")"
  IFS='|' read -r name pkg cmd <<EOF_META
$meta
EOF_META

  ensure_node || return 1
  ensure_npm_prefix

  reg="$(choose_npm_registry "$pkg")"
  latest="$(registry_latest "$pkg" "$reg" || true)"
  say "${BLUE}Installing/updating $name: ${pkg}@latest${RESET}"
  say "registry: $reg  latest: ${latest:-unknown, npm will resolve it}"

  npm install -g "${pkg}@latest" \
    --registry "$reg" \
    --include=optional \
    --ignore-scripts=false \
    --prefer-online

  hash -r 2>/dev/null || true
  say "${GREEN}$name done. Command version: $(command_version "$cmd" | head -n 1 || echo unavailable)${RESET}"
}

install_all() {
  install_or_update codex || true
  install_or_update claude || true
  install_or_update ccswitch || true
}

switch_source_mode() {
  say "Choose source mode:"
  say "1) auto     use official source if reachable, otherwise fallback to npmmirror"
  say "2) official official npm/node source only"
  say "3) china    npmmirror npm/node source only"
  printf "Select [current: %s]: " "$SOURCE_MODE"
  read -r s
  case "$s" in
    1) SOURCE_MODE="auto" ;;
    2) SOURCE_MODE="official" ;;
    3) SOURCE_MODE="china" ;;
    *) say "No change." ;;
  esac
}

clean_npm_cache() {
  ensure_node || return 1
  npm cache verify || true
  printf "Force clean npm cache? Usually only needed when @latest resolves unexpectedly. [y/N] "
  read -r yn
  case "${yn:-N}" in
    y|Y|yes|YES) npm cache clean --force ;;
    *) say "Skipped force cleaning." ;;
  esac
}

main_menu() {
  require_curl || true

  while true; do
    show_status
    cat <<MENU
请选择操作 / Choose an action:
  1) Install/update Codex CLI
  2) Install/update Claude Code
  3) Install/update cc-switch CLI
  4) Install/update all
  5) Switch source mode
  6) Install/repair Node.js v${NODE_MAJOR_LTS} LTS
  7) Check/clean npm cache
  r) Refresh status
  q) Quit
MENU
    printf "> "
    read -r ans
    case "$ans" in
      1) install_or_update codex ;;
      2) install_or_update claude ;;
      3) install_or_update ccswitch ;;
      4) install_all ;;
      5) switch_source_mode ;;
      6) install_node_lts ;;
      7) clean_npm_cache ;;
      r|R) : ;;
      q|Q) exit 0 ;;
      *) say "Invalid input." ;;
    esac
    printf "\nPress Enter to continue..."
    read -r _
  done
}

main_menu

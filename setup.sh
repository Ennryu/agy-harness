#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGINS_DIR="${HOME}/.gemini/config/plugins"
LINK_PATH="${PLUGINS_DIR}/agy-harness"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok()   { printf "${GREEN}✓${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}!${NC} %s\n" "$1"; }
fail() { printf "${RED}✗${NC} %s\n" "$1"; }

check_bin() {
  local name="$1" req="${2:-true}"
  if command -v "$name" >/dev/null 2>&1; then
    ok "bin: $name ($(command -v "$name"))"
    return 0
  elif [ "$req" = "true" ]; then
    fail "bin: $name (missing)"
    return 1
  else
    warn "bin: $name (optional, missing)"
    return 0
  fi
}

cmd_doctor() {
  local errors=0
  echo "=== agy-harness doctor ==="

  # 1. Core binaries
  check_bin agy true || errors=$((errors + 1))
  if command -v node >/dev/null 2>&1; then
    local major
    major="$(node -p 'process.versions.node.split(".")[0]')"
    if [ "$major" -ge 20 ]; then
      ok "bin: node (v$(node -p 'process.versions.node'))"
    else
      fail "bin: node >= 20 required (found v$(node -p 'process.versions.node'))"
      errors=$((errors + 1))
    fi
  else
    fail "bin: node (missing)"
    errors=$((errors + 1))
  fi
  check_bin rg false
  check_bin rtk true || errors=$((errors + 1))
  check_bin code-review-graph true || errors=$((errors + 1))
  check_bin serena true || errors=$((errors + 1))

  # 2. Plugins
  for p in agy-harness agy-fast code-review-graph serena rtk ponytail; do
    if [ -d "${PLUGINS_DIR}/${p}" ]; then
      ok "plugin: ${p}"
    else
      fail "plugin: ${p} (missing in ${PLUGINS_DIR})"
      errors=$((errors + 1))
    fi
  done

  # 3. Skills
  for s in "${HOME}/.gemini/skills/impeccable" "${HOME}/.agents/skills/gauntlet"; do
    if [ -d "$s" ]; then
      ok "skill: $(basename "$s") ($s)"
    else
      warn "skill: $(basename "$s") (not found at $s)"
    fi
  done

  # 4. Validate agy-harness plugin manifest strictly
  if command -v agy >/dev/null 2>&1; then
    if agy plugin validate "$REPO_DIR" --strict >/dev/null 2>&1; then
      ok "validate: agy-harness PASSED (--strict)"
    else
      fail "validate: agy-harness FAILED"
      agy plugin validate "$REPO_DIR" --strict || true
      errors=$((errors + 1))
    fi
  fi

  if [ "$errors" -gt 0 ]; then
    echo "Doctor finished with ${errors} error(s)."
    return 1
  fi
  echo "All required harness components are healthy."
}

cmd_install() {
  mkdir -p "$PLUGINS_DIR"

  # Link agy-harness plugin into Antigravity plugins dir
  if [ -L "$LINK_PATH" ] || [ -e "$LINK_PATH" ]; then
    rm -rf "$LINK_PATH"
  fi
  ln -s "$REPO_DIR" "$LINK_PATH"
  ok "Linked agy-harness -> $LINK_PATH"

  # Install agy-fast if missing
  if [ ! -d "${PLUGINS_DIR}/agy-fast" ]; then
    echo "Installing agy-fast..."
    curl -fsSL https://raw.githubusercontent.com/INK-Q/agy-fast/main/install.sh | sh
  fi

  # Enable present plugins via agy CLI
  if command -v agy >/dev/null 2>&1; then
    for p in agy-harness agy-fast code-review-graph serena rtk ponytail; do
      if [ -d "${PLUGINS_DIR}/${p}" ]; then
        agy plugin enable "$p" >/dev/null 2>&1 || true
      fi
    done
    ok "Enabled installed harness plugins via agy CLI"
  fi

  cmd_doctor
}

cmd_uninstall() {
  if [ -L "$LINK_PATH" ]; then
    rm "$LINK_PATH"
    ok "Removed symlink $LINK_PATH"
  else
    warn "No symlink found at $LINK_PATH"
  fi
}

case "${1:-doctor}" in
  install)   cmd_install ;;
  doctor)    cmd_doctor ;;
  uninstall) cmd_uninstall ;;
  *)
    echo "Usage: $0 {install|doctor|uninstall}"
    exit 1
    ;;
esac

#!/usr/bin/env bash
set -euo pipefail

# agy-harness one-script installer & doctor
# Remote: curl -fsSL https://raw.githubusercontent.com/Ennryu/agy-harness/main/setup.sh | bash
# Local : ./setup.sh [install|doctor|uninstall]

HARNESS_REPO="https://github.com/Ennryu/agy-harness.git"
DEFAULT_CLONE_DIR="${AGY_HARNESS_DIR:-${HOME}/agy-harness}"
PLUGINS_DIR="${HOME}/.gemini/config/plugins"
LINK_PATH="${PLUGINS_DIR}/agy-harness"

# Ensure ~/.local/bin is in PATH for rtk / agy
export PATH="${HOME}/.local/bin:${PATH}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok()   { printf "${GREEN}✓${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}!${NC} %s\n" "$1"; }
fail() { printf "${RED}✗${NC} %s\n" "$1"; }

# Bootstrap when executed via `curl ... | bash`
SCRIPT_PATH="${BASH_SOURCE[0]:-}"
if [ -z "$SCRIPT_PATH" ] || [ ! -f "$(dirname "$SCRIPT_PATH")/plugin.json" ]; then
  if [ -d "${DEFAULT_CLONE_DIR}/.git" ]; then
    git -C "$DEFAULT_CLONE_DIR" pull --ff-only
  else
    git clone "$HARNESS_REPO" "$DEFAULT_CLONE_DIR"
  fi
  exec bash "${DEFAULT_CLONE_DIR}/setup.sh" "${1:-install}"
fi

REPO_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"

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
  check_bin ast-grep true || errors=$((errors + 1))
  check_bin python3 false
  check_bin agy-auth false

  # 2. Plugins
  for p in agy-harness agy-fast rtk ponytail modern-web-guidance; do
    if [ -d "${PLUGINS_DIR}/${p}" ]; then
      ok "plugin: ${p}"
    else
      fail "plugin: ${p} (missing in ${PLUGINS_DIR})"
      errors=$((errors + 1))
    fi
  done

  # 3. Skills
  if [ -d "${HOME}/.gemini/config/skills/impeccable" ]; then
    ok "skill: impeccable (${HOME}/.gemini/config/skills/impeccable)"
  elif [ -d "${HOME}/.gemini/skills/impeccable" ]; then
    ok "skill: impeccable (${HOME}/.gemini/skills/impeccable)"
  else
    warn "skill: impeccable (not found in ~/.gemini/config/skills or ~/.gemini/skills)"
  fi
  if [ -d "${HOME}/.agents/skills/gauntlet" ]; then
    ok "skill: gauntlet (${HOME}/.agents/skills/gauntlet)"
  else
    warn "skill: gauntlet (not found at ${HOME}/.agents/skills/gauntlet)"
  fi
  if [ -d "${HOME}/.gemini/config/skills/open-code-review-delegate" ]; then
    ok "skill: open-code-review-delegate (${HOME}/.gemini/config/skills/open-code-review-delegate)"
  elif [ -d "${HOME}/.gemini/skills/open-code-review-delegate" ]; then
    ok "skill: open-code-review-delegate (${HOME}/.gemini/skills/open-code-review-delegate)"
  else
    warn "skill: open-code-review-delegate (not found in ~/.gemini/config/skills or ~/.gemini/skills)"
  fi
  for s in qa-testing-mastery software-testing-playwright; do
    if [ -f "${LINK_PATH}/skills/${s}/SKILL.md" ]; then
      ok "skill: ${s} (${LINK_PATH}/skills/${s})"
    else
      fail "skill: ${s} (missing in ${LINK_PATH}/skills/${s})"
      errors=$((errors + 1))
    fi
  done

  # 3b. Statusline widget
  if [ -x "${HOME}/.gemini/antigravity-cli/statusline.py" ]; then
    ok "statusline: ${HOME}/.gemini/antigravity-cli/statusline.py"
  else
    warn "statusline: not installed at ${HOME}/.gemini/antigravity-cli/statusline.py"
  fi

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

  # 1. Link agy-harness plugin
  if [ -L "$LINK_PATH" ] || [ -e "$LINK_PATH" ]; then
    rm -rf "$LINK_PATH"
  fi
  ln -s "$REPO_DIR" "$LINK_PATH"
  ok "Linked agy-harness -> $LINK_PATH"

  # 2. agy-fast
  if [ ! -d "${PLUGINS_DIR}/agy-fast" ]; then
    echo "Installing agy-fast..."
    curl -fsSL https://raw.githubusercontent.com/INK-Q/agy-fast/main/install.sh | sh
  fi

  # 3. rtk (binary + Antigravity plugin)
  if ! command -v rtk >/dev/null 2>&1; then
    echo "Installing rtk..."
    curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
  fi
  if [ ! -d "${PLUGINS_DIR}/rtk" ] && command -v rtk >/dev/null 2>&1; then
    echo "Configuring rtk plugin for Antigravity..."
    rtk init -g --agent antigravity
  fi

  # 4. ast-grep (zero-daemon AST CLI)
  if ! command -v ast-grep >/dev/null 2>&1; then
    if command -v npm >/dev/null 2>&1; then
      echo "Installing ast-grep..."
      npm install -g --prefix "${HOME}/.local" @ast-grep/cli
    else
      warn "npm not found; install ast-grep manually (https://ast-grep.github.io)"
    fi
  fi

  # 5. ponytail plugin
  if [ ! -d "${PLUGINS_DIR}/ponytail" ] && command -v agy >/dev/null 2>&1; then
    echo "Installing ponytail plugin..."
    agy plugin install https://github.com/DietrichGebert/ponytail
  fi

  # 5b. modern-web-guidance plugin (Google Chrome)
  if [ ! -d "${PLUGINS_DIR}/modern-web-guidance" ] && command -v agy >/dev/null 2>&1; then
    echo "Installing modern-web-guidance plugin..."
    agy plugin install https://github.com/GoogleChrome/modern-web-guidance
  fi

  # 6. impeccable skill
  if [ ! -d "${HOME}/.gemini/config/skills/impeccable" ] && [ ! -d "${HOME}/.gemini/skills/impeccable" ] && command -v npx >/dev/null 2>&1; then
    echo "Installing impeccable skill..."
    npx -y impeccable install -y --providers=antigravity --scope=global \
      || npx -y skills add pbakaus/impeccable -a antigravity -g -y \
      || warn "impeccable auto-install failed; run 'npx impeccable install' manually"
  fi

  # 7. gauntlet skill (from Ennryu/pi-agent-config)
  if [ ! -d "${HOME}/.agents/skills/gauntlet" ]; then
    local pi_dir="${HOME}/pi-agent-config"
    if [ ! -d "$pi_dir" ]; then
      echo "Cloning pi-agent-config for gauntlet skill..."
      git clone https://github.com/Ennryu/pi-agent-config.git "$pi_dir" \
        || warn "pi-agent-config clone failed; clone manually to ${pi_dir} for gauntlet skill"
    fi
    if [ -d "${pi_dir}/skills/gauntlet" ]; then
      mkdir -p "${HOME}/.agents"
      if [ ! -e "${HOME}/.agents/skills" ]; then
        ln -s "${pi_dir}/skills" "${HOME}/.agents/skills"
      else
        ln -sfn "${pi_dir}/skills/gauntlet" "${HOME}/.agents/skills/gauntlet"
      fi
      ok "Linked gauntlet skill"
    fi
  fi

  # 8. open-code-review-delegate skill (alibaba/open-code-review, host-agent delegate mode)
  if [ ! -d "${HOME}/.gemini/config/skills/open-code-review-delegate" ] && [ ! -d "${HOME}/.gemini/skills/open-code-review-delegate" ] && command -v npx >/dev/null 2>&1; then
    echo "Installing open-code-review-delegate skill..."
    npx -y skills add alibaba/open-code-review --skill open-code-review-delegate -a antigravity-cli -g -y \
      || warn "open-code-review-delegate skill auto-install failed; run 'npx skills add alibaba/open-code-review --skill open-code-review-delegate -a antigravity-cli -g -y' manually"
  fi

  # 9. agy-auth (multi-account switcher for agy CLI & Desktop)
  if ! command -v agy-auth >/dev/null 2>&1; then
    if command -v npm >/dev/null 2>&1; then
      echo "Installing agy-auth..."
      npm install -g --prefix "${HOME}/.local" @fikrilal/agy-auth \
        || warn "agy-auth auto-install failed; run 'npm install -g --prefix ~/.local @fikrilal/agy-auth' manually"
    else
      warn "npm not found; install @fikrilal/agy-auth manually"
    fi
  fi
  if command -v agy-auth >/dev/null 2>&1 && command -v fish >/dev/null 2>&1 && [ ! -f "${HOME}/.config/fish/functions/agy.fish" ]; then
    mkdir -p "${HOME}/.config/fish/functions"
    cat > "${HOME}/.config/fish/functions/agy.fish" <<'EOF'
function agy --wraps agy
  switch "$argv[1]"
    case auth
      agy-auth $argv[2..]
    case list ls add login switch use rotate remove rm alias current status
      agy-auth $argv
    case '*'
      command agy $argv
  end
end
EOF
    ok "Installed fish wrapper -> ~/.config/fish/functions/agy.fish"
  fi

  # 10. Apply portable Antigravity CLI settings & statusline widget (merge defaults without clobbering local overrides)
  if [ -f "${REPO_DIR}/config/statusline.py" ]; then
    local statusline_dst="${HOME}/.gemini/antigravity-cli/statusline.py"
    mkdir -p "$(dirname "$statusline_dst")"
    chmod +x "${REPO_DIR}/config/statusline.py"
    ln -sfn "${REPO_DIR}/config/statusline.py" "$statusline_dst"
    ok "Linked statusline widget -> $statusline_dst"
  fi
  if [ -f "${REPO_DIR}/config/settings.json" ] && command -v node >/dev/null 2>&1; then
    local agy_settings="${HOME}/.gemini/antigravity-cli/settings.json"
    mkdir -p "$(dirname "$agy_settings")"
    node -e '
      const fs = require("fs");
      const os = require("os");
      const [src, dst] = process.argv.slice(1);
      const defaults = JSON.parse(fs.readFileSync(src, "utf8"));
      const current = fs.existsSync(dst) ? JSON.parse(fs.readFileSync(dst, "utf8")) : {};
      const mergedAllow = Array.from(new Set([
        ...(defaults.permissions?.allow || []),
        ...(current.permissions?.allow || [])
      ]));
      const statusLine = current.statusLine?.command
        ? current.statusLine
        : defaults.statusLine
          ? { ...defaults.statusLine, command: defaults.statusLine.command.replace(/^~/, os.homedir()) }
          : undefined;
      const merged = {
        ...defaults,
        ...current,
        ...(statusLine ? { statusLine } : {}),
        permissions: { ...(defaults.permissions || {}), ...(current.permissions || {}), allow: mergedAllow }
      };
      fs.writeFileSync(dst, JSON.stringify(merged, null, 2) + "\n", { mode: 0o600 });
    ' "${REPO_DIR}/config/settings.json" "$agy_settings"
    ok "Merged Antigravity CLI settings -> $agy_settings"
  fi

  # 11. Enable all installed plugins via agy CLI
  if command -v agy >/dev/null 2>&1; then
    for p in agy-harness agy-fast rtk ponytail modern-web-guidance; do
      if [ -d "${PLUGINS_DIR}/${p}" ]; then
        agy plugin enable "$p" >/dev/null 2>&1 || true
      fi
    done
    ok "Enabled all harness plugins via agy CLI"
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

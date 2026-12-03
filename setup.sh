#!/usr/bin/env bash
set -euo pipefail

# agy-harness one-script installer & doctor
# Remote: curl -fsSL https://raw.githubusercontent.com/Ennryu/agy-harness/main/setup.sh | bash
# Local : ./setup.sh [install|doctor|uninstall]

HARNESS_REPO="https://github.com/Ennryu/agy-harness.git"
DEFAULT_CLONE_DIR="${AGY_HARNESS_DIR:-${HOME}/agy-harness}"
PLUGINS_DIR="${HOME}/.gemini/config/plugins"
LINK_PATH="${PLUGINS_DIR}/agy-harness"

# Ensure ~/.local/bin is in PATH for uv / rtk / code-review-graph / serena / agy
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

ensure_uv() {
  if ! command -v uv >/dev/null 2>&1; then
    echo "Installing uv..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
    export PATH="${HOME}/.local/bin:${PATH}"
  fi
}

write_crg_plugin() {
  local bin_path="$1"
  local dir="${PLUGINS_DIR}/code-review-graph"
  mkdir -p "${dir}/rules"
  cat > "${dir}/plugin.json" <<'EOF'
{
  "name": "code-review-graph",
  "description": "Local-first Tree-sitter code knowledge graph MCP server for impact analysis and reviews"
}
EOF
  cat > "${dir}/mcp_config.json" <<EOF
{
  "mcpServers": {
    "code-review-graph": {
      "command": "${bin_path}",
      "args": ["serve"]
    }
  }
}
EOF
  cat > "${dir}/rules/AGENTS.md" <<'EOF'
# Code Intelligence (Serena + code-review-graph)

- Use **code-review-graph** MCP tools first for repo overview, impact radius, affected flows, and PR/change review (`detect_changes_tool`, `get_impact_radius_tool`, `get_review_context_tool`, `query_graph_tool`). If a repo has no graph yet, build it with `code-review-graph build` or fall back to normal search.
- Use **Serena** MCP tools for exact LSP symbol lookup, finding references, and symbol-level edits instead of reading entire large files.
- Always verify behavior in actual source before non-trivial edits; source wins over a stale graph.
EOF
}

write_serena_plugin() {
  local bin_path="$1"
  local dir="${PLUGINS_DIR}/serena"
  mkdir -p "$dir"
  cat > "${dir}/plugin.json" <<'EOF'
{
  "name": "serena",
  "description": "LSP-backed semantic symbol search, references, and editing MCP server"
}
EOF
  cat > "${dir}/mcp_config.json" <<EOF
{
  "mcpServers": {
    "serena": {
      "command": "${bin_path}",
      "args": [
        "start-mcp-server",
        "--context",
        "claude-code",
        "--project-from-cwd",
        "--open-web-dashboard",
        "false"
      ]
    }
  }
}
EOF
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

  # 4. code-review-graph (binary + plugin)
  if ! command -v code-review-graph >/dev/null 2>&1; then
    ensure_uv
    echo "Installing code-review-graph..."
    uv tool install code-review-graph
  fi
  if [ ! -d "${PLUGINS_DIR}/code-review-graph" ] && command -v code-review-graph >/dev/null 2>&1; then
    write_crg_plugin "$(command -v code-review-graph)"
    ok "Created code-review-graph plugin"
  fi

  # 5. serena (binary + plugin)
  if ! command -v serena >/dev/null 2>&1; then
    ensure_uv
    echo "Installing serena-agent..."
    uv tool install --python 3.13 serena-agent
  fi
  if [ ! -d "${PLUGINS_DIR}/serena" ] && command -v serena >/dev/null 2>&1; then
    write_serena_plugin "$(command -v serena)"
    ok "Created serena plugin"
  fi

  # 6. ponytail plugin
  if [ ! -d "${PLUGINS_DIR}/ponytail" ] && command -v agy >/dev/null 2>&1; then
    echo "Installing ponytail plugin..."
    agy plugin install https://github.com/DietrichGebert/ponytail
  fi

  # 7. impeccable skill
  if [ ! -d "${HOME}/.gemini/skills/impeccable" ] && command -v npx >/dev/null 2>&1; then
    echo "Installing impeccable skill..."
    npx -y impeccable install -y --providers=antigravity --scope=global \
      || npx -y skills add pbakaus/impeccable -a antigravity -g -y \
      || warn "impeccable auto-install failed; run 'npx impeccable install' manually"
  fi

  # 8. gauntlet skill (from Ennryu/pi-agent-config)
  if [ ! -d "${HOME}/.agents/skills/gauntlet" ]; then
    local pi_dir="${HOME}/pi-agent-config"
    if [ ! -d "$pi_dir" ]; then
      echo "Cloning pi-agent-config for gauntlet skill..."
      git clone https://github.com/Ennryu/pi-agent-config.git "$pi_dir"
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

  # 9. Enable all installed plugins via agy CLI
  if command -v agy >/dev/null 2>&1; then
    for p in agy-harness agy-fast code-review-graph serena rtk ponytail; do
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

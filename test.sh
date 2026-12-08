#!/usr/bin/env bash
set -euo pipefail

# agy-harness test suite
# Usage: ./test.sh [--live] [--install]
#   (default) : offline repo integrity + isolated $HOME smoke tests
#   --live    : also verify the current machine's installed harness stack
#   --install : also run full ./setup.sh install in an isolated temp $HOME (uses network)

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_HOME="$HOME"
export PATH="${HOME}/.local/bin:${HOME}/go/bin:${PATH}"

LIVE=false
INSTALL=false
for arg in "$@"; do
  case "$arg" in
    --live)    LIVE=true ;;
    --install) INSTALL=true ;;
    *)
      echo "Usage: $0 [--live] [--install]"
      exit 1
      ;;
  esac
done

PASS=0
FAIL=0

pass() { printf '\033[0;32m✓\033[0m %s\n' "$1"; PASS=$((PASS + 1)); }
fail() { printf '\033[0;31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL + 1)); }

run_test() {
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    pass "$name"
  else
    fail "$name"
  fi
}

echo "=== agy-harness tests ==="

# 1. Shell & script syntax
run_test "bash -n setup.sh" bash -n "${REPO_DIR}/setup.sh"
run_test "bash -n test.sh"  bash -n "${REPO_DIR}/test.sh"
if command -v python3 >/dev/null 2>&1; then
  run_test "python3 ast.parse config/statusline.py" python3 -c 'import ast, sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "${REPO_DIR}/config/statusline.py"
fi

# 2. JSON validity & cross-file consistency (manifest <-> setup.sh, README.md, rules/AGENTS.md)
if node -e '
  const fs = require("fs");
  const path = require("path");
  const dir = process.argv[1];
  const read = (f) => fs.readFileSync(path.join(dir, f), "utf8");

  const plugin = JSON.parse(read("plugin.json"));
  const manifest = JSON.parse(read("manifest.json"));
  const settings = JSON.parse(read("config/settings.json"));

  if (plugin.name !== manifest.name) throw new Error("plugin.json and manifest.json name mismatch");
  if (!Array.isArray(settings.permissions?.allow)) throw new Error("config/settings.json missing permissions.allow");

  const docs = {
    "setup.sh": read("setup.sh"),
    "README.md": read("README.md"),
    "rules/AGENTS.md": read("rules/AGENTS.md"),
  };

  const missing = [];
  for (const group of [manifest.plugins, manifest.skills]) {
    for (const item of group) {
      for (const [file, content] of Object.entries(docs)) {
        if (!content.includes(item.name)) missing.push(`${item.name} missing in ${file}`);
      }
    }
  }
  if (missing.length) throw new Error(missing.join("; "));
' "$REPO_DIR"; then
  pass "JSON schemas valid & manifest synced across setup.sh, README.md, rules/AGENTS.md"
else
  fail "JSON schemas valid & manifest synced across setup.sh, README.md, rules/AGENTS.md"
fi

# 3. Strict Antigravity plugin validation (if agy CLI is present)
if command -v agy >/dev/null 2>&1; then
  run_test "agy plugin validate --strict" agy plugin validate "$REPO_DIR" --strict
fi

# 4. Isolated $HOME smoke tests (no network, no side effects on real $HOME)
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "$TMP_HOME"' EXIT

if command -v python3 >/dev/null 2>&1; then
  if out="$(printf '{"model":{"display_name":"TestModel"},"context_window":{"used_percentage":42}}' | XDG_CACHE_HOME="$TMP_HOME" python3 "${REPO_DIR}/config/statusline.py")" \
    && [[ "$out" == *"TestModel"* ]] && [[ "$out" == *"42%"* ]]; then
    pass "statusline.py renders valid stdin JSON"
  else
    fail "statusline.py renders valid stdin JSON"
  fi
  if printf 'null' | XDG_CACHE_HOME="$TMP_HOME" python3 "${REPO_DIR}/config/statusline.py" >/dev/null 2>&1 \
    && printf '{bad' | XDG_CACHE_HOME="$TMP_HOME" python3 "${REPO_DIR}/config/statusline.py" >/dev/null 2>&1; then
    pass "statusline.py handles non-dict and invalid stdin safely"
  else
    fail "statusline.py handles non-dict and invalid stdin safely"
  fi
fi

if HOME="$TMP_HOME" bash "${REPO_DIR}/setup.sh" invalid-cmd >/dev/null 2>&1; then
  fail "setup.sh rejects unknown subcommand"
else
  pass "setup.sh rejects unknown subcommand"
fi

if HOME="$TMP_HOME" bash "${REPO_DIR}/setup.sh" doctor >/dev/null 2>&1; then
  fail "setup.sh doctor fails on empty HOME"
else
  pass "setup.sh doctor fails on empty HOME"
fi

mkdir -p "${TMP_HOME}/.gemini/config/plugins"
ln -s "$REPO_DIR" "${TMP_HOME}/.gemini/config/plugins/agy-harness"
if HOME="$TMP_HOME" bash "${REPO_DIR}/setup.sh" uninstall >/dev/null 2>&1 \
  && [ ! -e "${TMP_HOME}/.gemini/config/plugins/agy-harness" ] \
  && HOME="$TMP_HOME" bash "${REPO_DIR}/setup.sh" uninstall >/dev/null 2>&1; then
  pass "setup.sh uninstall removes symlink and is idempotent"
else
  fail "setup.sh uninstall removes symlink and is idempotent"
fi

# 5. Live environment checks (--live)
if [ "$LIVE" = true ]; then
  echo "=== live environment checks ==="
  run_test "live: ./setup.sh doctor" bash "${REPO_DIR}/setup.sh" doctor

  if node -e '
    const fs = require("fs");
    const os = require("os");
    const path = require("path");
    const manifest = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const home = os.homedir();
    const missing = [];
    for (const s of manifest.skills) {
      const p = s.path.replace(/^~/, home);
      if (!fs.existsSync(path.join(p, "SKILL.md"))) missing.push(`${s.name} (${p}/SKILL.md)`);
    }
    if (missing.length) {
      console.error("Missing SKILL.md:", missing.join(", "));
      process.exit(1);
    }
  ' "${REPO_DIR}/manifest.json"; then
    pass "live: all manifest skills have SKILL.md"
  else
    fail "live: all manifest skills have SKILL.md"
  fi
fi

# 6. Isolated end-to-end install test (--install, uses network)
if [ "$INSTALL" = true ]; then
  echo "=== isolated install test ==="
  INSTALL_HOME="$(mktemp -d)"
  trap 'rm -rf "$TMP_HOME" "$INSTALL_HOME"' EXIT

  mkdir -p "${INSTALL_HOME}/.gemini/antigravity-cli"
  cat > "${INSTALL_HOME}/.gemini/antigravity-cli/settings.json" <<'EOF'
{
  "customKey": "keep-me",
  "permissions": {
    "allow": ["command(custom-tool)"]
  }
}
EOF

  INSTALL_LOG="${INSTALL_HOME}/install.log"
  if HOME="$INSTALL_HOME" \
    GIT_TERMINAL_PROMPT=0 \
    GIT_CONFIG_GLOBAL="${REAL_HOME}/.gitconfig" \
    GH_CONFIG_DIR="${REAL_HOME}/.config/gh" \
    bash "${REPO_DIR}/setup.sh" install </dev/null >"$INSTALL_LOG" 2>&1; then
    pass "install: ./setup.sh install + doctor succeeded in isolated HOME"
  else
    fail "install: ./setup.sh install + doctor succeeded in isolated HOME"
    tail -n 20 "$INSTALL_LOG" >&2 || true
  fi

  if node -e '
    const fs = require("fs");
    const [src, dst] = process.argv.slice(1);
    const defaults = JSON.parse(fs.readFileSync(src, "utf8"));
    const merged = JSON.parse(fs.readFileSync(dst, "utf8"));
    if (merged.customKey !== "keep-me") throw new Error("lost user customKey");
    const allow = merged.permissions?.allow || [];
    if (!allow.includes("command(custom-tool)")) throw new Error("lost user allow entry");
    for (const entry of defaults.permissions?.allow || []) {
      if (!allow.includes(entry)) throw new Error(`missing default allow: ${entry}`);
    }
  ' "${REPO_DIR}/config/settings.json" "${INSTALL_HOME}/.gemini/antigravity-cli/settings.json"; then
    pass "install: settings.json merge preserved user keys and added defaults"
  else
    fail "install: settings.json merge preserved user keys and added defaults"
  fi
fi

echo "Summary: ${PASS} passed, ${FAIL} failed"
[ "$FAIL" -eq 0 ]

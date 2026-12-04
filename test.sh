#!/usr/bin/env bash
set -euo pipefail

# agy-harness test suite
# Usage: ./test.sh [--live]
#   (default) : offline repo integrity + isolated $HOME smoke tests
#   --live    : also verify the current machine's installed harness stack

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIVE=false
[ "${1:-}" = "--live" ] && LIVE=true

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

# 1. Shell syntax
run_test "bash -n setup.sh" bash -n "${REPO_DIR}/setup.sh"
run_test "bash -n test.sh"  bash -n "${REPO_DIR}/test.sh"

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

echo "Summary: ${PASS} passed, ${FAIL} failed"
[ "$FAIL" -eq 0 ]

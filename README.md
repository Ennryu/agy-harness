# agy-harness

Personal Google Antigravity agent harness that unifies your installed tools into a single, conflict-free setup and installs/verifies the entire stack with **one script**.

## One-Script Install (Fresh Machine)

Requires `git`, `curl`, `node >= 20`, and `agy` CLI (`uv` is auto-installed if missing):

```bash
curl -fsSL https://raw.githubusercontent.com/Ennryu/agy-harness/main/setup.sh | bash
```

Or from a local clone:

```bash
./setup.sh install    # Install & enable entire stack + run doctor
./setup.sh doctor     # Health check binaries, plugins, skills, strict validation
./setup.sh uninstall  # Unlink agy-harness plugin only
```

After `install`, start a **new `agy` session** so Antigravity loads all hooks, MCP servers, and [rules/AGENTS.md](rules/AGENTS.md).

## Harness Stack

| Layer | Component | Role | Auto-Installed By `setup.sh` |
| :--- | :--- | :--- | :--- |
| **Conductor** | `agy-harness` (this repo) | Unified routing & workflow escalation rules | Symlink to `~/.gemini/config/plugins/agy-harness` |
| **Speed & Tokens** | `agy-fast` | Batched search/outline/edits/checks + `SessionStart` snapshot | Official `install.sh` |
| **Shell Hygiene** | `rtk` | `PreToolUse` hook condensing noisy `run_command` output | Official `install.sh` + `rtk init -g --agent antigravity` |
| **Code Intelligence** | `code-review-graph` | Tree-sitter knowledge graph for impact radius & affected flows | `uv tool install code-review-graph` + plugin config |
| **Semantic LSP** | `serena` | Exact LSP symbol lookup, references, and symbol-level edits | `uv tool install --python 3.13 serena-agent` + plugin config |
| **Discipline** | `ponytail` | Smallest-complete-change rule + review/audit/debt skills | `agy plugin install DietrichGebert/ponytail` |
| **Big Tasks** | `gauntlet` | Structured `brainstorm → spec → worktree → implement → test → PR` | Clones `Ennryu/pi-agent-config` + symlinks skill |
| **Frontend UI** | `impeccable` | UI/UX design, critique, audit, polish, and tokens | `npx impeccable install` |

## Customization

- Edit [rules/AGENTS.md](rules/AGENTS.md) to tune tool precedence or workflow gates (changes apply immediately via symlink on the next session).
- Update [manifest.json](manifest.json) when adding or removing plugins/skills from your stack.

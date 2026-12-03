# agy-harness

Personal Google Antigravity agent harness that unifies your installed tools into a single, conflict-free setup and bootstraps/verifies them from one repo.

## Harness Stack

| Layer | Component | Role |
| :--- | :--- | :--- |
| **Conductor** | `agy-harness` (this repo) | Unified routing & workflow escalation rules (`rules/AGENTS.md`) |
| **Speed & Tokens** | `agy-fast` | Batched search/outline/edits/checks + `SessionStart` snapshot |
| **Shell Hygiene** | `rtk` | `PreToolUse` hook condensing noisy `run_command` output |
| **Code Intelligence** | `code-review-graph` | Tree-sitter knowledge graph for impact radius & affected flows |
| **Semantic LSP** | `serena` | Exact LSP symbol lookup, references, and symbol-level edits |
| **Discipline** | `ponytail` | Smallest-complete-change rule + review/audit/debt skills |
| **Big Tasks** | `gauntlet` | Structured `brainstorm → spec → worktree → implement → test → PR` |
| **Frontend UI** | `impeccable` | UI/UX design, critique, audit, polish, and tokens |

## Usage

```bash
# Link agy-harness plugin, install missing agy-fast, enable plugins, and run health check
./setup.sh install

# Verify all binaries, plugins, skills, and strict plugin validation
./setup.sh doctor

# Unlink agy-harness plugin (keeps other plugins untouched)
./setup.sh uninstall
```

After `install`, start a **new `agy` session** so Antigravity loads `agy-harness/rules/AGENTS.md`.

## Customization

- Edit [rules/AGENTS.md](rules/AGENTS.md) to tune tool precedence or workflow gates (changes apply immediately via symlink on the next session).
- Update [manifest.json](manifest.json) when adding or removing plugins/skills from your stack.

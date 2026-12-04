# agy-harness

Personal Google Antigravity agent harness that unifies your installed tools into a single, conflict-free setup and installs/verifies the entire stack with **one script**.

## One-Script Install (Fresh Machine)

Requires `git`, `curl`, `node >= 20`, and `agy` CLI:

```bash
curl -fsSL https://raw.githubusercontent.com/Ennryu/agy-harness/main/setup.sh | bash
```

Or from a local clone:

```bash
./setup.sh install    # Install & enable entire stack + run doctor
./setup.sh doctor     # Health check binaries, plugins, skills, strict validation
./setup.sh uninstall  # Unlink agy-harness plugin only
./test.sh             # Run repo & isolated smoke tests (--live to also test this machine)
```

After `install`, start a **new `agy` session** so Antigravity loads all hooks, MCP servers, and [rules/AGENTS.md](rules/AGENTS.md).

## Harness Stack

| Layer | Component | Role | Auto-Installed By `setup.sh` |
| :--- | :--- | :--- | :--- |
| **Conductor** | `agy-harness` (this repo) | Unified routing & workflow escalation rules | Symlink to `~/.gemini/config/plugins/agy-harness` |
| **Speed & Tokens** | `agy-fast` | Batched search/outline/edits/checks + `SessionStart` snapshot | Official `install.sh` |
| **Shell Hygiene** | `rtk` | `PreToolUse` hook condensing noisy `run_command` output | Official `install.sh` + `rtk init -g --agent antigravity` |
| **AST Search & Refactor** | `ast-grep` | Zero-daemon Rust CLI for AST-aware symbol search & structural edits | `npm install -g @ast-grep/cli` |
| **Discipline** | `ponytail` | Smallest-complete-change rule + review/audit/debt skills | `agy plugin install DietrichGebert/ponytail` |
| **Big Tasks** | `gauntlet` | Structured `brainstorm → spec → worktree → implement → test → PR` | Clones `Ennryu/pi-agent-config` + symlinks skill |
| **Frontend UI** | `impeccable` | UI/UX design, critique, audit, polish, and tokens | `npx impeccable install` |
| **Code Review** | `open-code-review-delegate` | Structured PR & git diff code review skill using host agent model (`alibaba/open-code-review`) | `npx skills add alibaba/open-code-review --skill open-code-review-delegate -a antigravity-cli -g -y` |
| **Account Switcher** | `agm` | Multi-account switcher & quota checker for `agy` / IDE | `go install github.com/shyim/agm@latest` + `~/.local/bin/agm` symlink (optional, requires `go`) |

## Account Switching (`agm`)

```bash
agm login                            # Add a Google account via browser OAuth
agm import-cli                       # Import current agy account without re-login
agm list                             # List accounts + quota summary
agm switch <email|alias> --target agy
agm auto-switch                      # Switch to the account with most quota
```

On **Windows** (PowerShell):
```powershell
go install github.com/shyim/agm@latest
# Optional tab-completion:
New-Item -ItemType File -Path $PROFILE -Force | Out-Null
Add-Content $PROFILE 'agm completion powershell | Out-String | Invoke-Expression'
```

## Customization

- Edit [rules/AGENTS.md](rules/AGENTS.md) to tune tool precedence or workflow gates (changes apply immediately via symlink on the next session).
- Edit [config/settings.json](config/settings.json) for portable Antigravity CLI defaults (model, theme, `artifactReviewPolicy`, safe `permissions.allow`; merged non-destructively into `~/.gemini/antigravity-cli/settings.json` on `install`).
- Update [manifest.json](manifest.json) when adding or removing plugins/skills from your stack.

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
./test.sh             # Run repo & isolated smoke tests (--live, --install)
```

After `install`, start a **new `agy` session** so Antigravity loads all hooks, MCP servers, and [rules/AGENTS.md](rules/AGENTS.md).

## Harness Stack

| Layer | Component | Role | Auto-Installed By `setup.sh` |
| :--- | :--- | :--- | :--- |
| **Conductor** | `agy-harness` (this repo) | Unified routing rules + Hard Workflow Gates (`hooks.json`: `fe-gate`, `size-gate`, `verify-gate`) | Symlink to `~/.gemini/config/plugins/agy-harness` |
| **Speed & Tokens** | `agy-fast` | Batched search/outline/edits/checks + `SessionStart` snapshot | Official `install.sh` |
| **Shell Hygiene** | `rtk` | `PreToolUse` hook condensing noisy `run_command` output | Official `install.sh` + `rtk init -g --agent antigravity` |
| **AST Search & Refactor** | `ast-grep` | Zero-daemon Rust CLI for AST-aware symbol search & structural edits | `npm install -g @ast-grep/cli` |
| **Discipline** | `ponytail` | Smallest-complete-change rule + review/audit/debt skills | `agy plugin install DietrichGebert/ponytail` |
| **Big Tasks** | `gauntlet` | Structured `brainstorm → spec → worktree → implement → test → PR` | Clones `Ennryu/pi-agent-config` + symlinks skill |
| **Frontend UI** | `impeccable` | UI/UX design, critique, audit, polish, and tokens | `npx impeccable install` |
| **Web Platform** | `modern-web-guidance` | Modern HTML/CSS/client-side JS best practices & Chrome Extensions MV3 (`GoogleChrome/modern-web-guidance`) | `agy plugin install https://github.com/GoogleChrome/modern-web-guidance` |
| **Code Review** | `open-code-review-delegate` | Structured PR & git diff code review skill using host agent model (`alibaba/open-code-review`) | `npx skills add alibaba/open-code-review --skill open-code-review-delegate -a antigravity-cli -g -y` |
| **QA Strategy** | `qa-testing-mastery` | End-to-end QA process, test design (EP/BVA/RTM), risk-based sign-off, and Agentic QA + MCP | Bundled in `agy-harness` (`skills/qa-testing-mastery`) |
| **Playwright E2E/API** | `software-testing-playwright` | Playwright UI/API automation, network mocking, edge cases, XSS, accessibility, and POM | Bundled in `agy-harness` (`skills/software-testing-playwright`) |
| **Account Switcher** | `agy-auth` | Multi-account switcher & quota checker for `agy` CLI & Desktop (Linux/macOS/Windows) | `npm install -g --prefix ~/.local @fikrilal/agy-auth` (optional) |
| **Statusline Widget** | `statusline.py` | Live CLI bottom bar showing active model, context %, and 5h/weekly quota bars (60s async cache) | Symlink `config/statusline.py` -> `~/.gemini/antigravity-cli/statusline.py` |

## Account Switching (`agy-auth`)

```bash
agy-auth add            # Import current agy / Desktop account
agy-auth login          # Add an account via Google OAuth
agy-auth list --live    # List accounts + live status
agy-auth switch --live  # Interactive account switcher
agy-auth usage --all    # Show quota usage across all accounts
```

On **Linux (`fish`)**, `setup.sh` also installs `~/.config/fish/functions/agy.fish` so you can run `agy list`, `agy switch`, `agy login`, `agy add`, `agy rotate`, or `agy auth usage --all` directly without shadowing built-in `agy` commands.

On **Windows** (PowerShell):
```powershell
npm install -g @fikrilal/agy-auth
```

## Customization

- Edit [rules/AGENTS.md](rules/AGENTS.md) to tune tool precedence or workflow gates (changes apply immediately via symlink on the next session).
- Edit [config/settings.json](config/settings.json) for portable Antigravity CLI defaults (model, theme, `artifactReviewPolicy`, safe `permissions.allow`; merged non-destructively into `~/.gemini/antigravity-cli/settings.json` on `install`).
- Update [manifest.json](manifest.json) when adding or removing plugins/skills from your stack.

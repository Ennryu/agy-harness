# Personal Agent Harness (Conductor Rules)

Unified routing and conflict-resolution rules coordinating your lightweight Antigravity stack (`agy-harness`, `agy-fast`, `ast-grep`, `rtk`, `ponytail`, `gauntlet`, `impeccable`, `modern-web-guidance`, `open-code-review-delegate`, `qa-testing-mastery`, `software-testing-playwright`).

## 1. Workflow & Scope Gate (No Rule Clashes)

| Task Type | Process Owner | Code Discipline |
| :--- | :--- | :--- |
| **Small / normal coding or bug fix** | `ponytail` (1–2 files, no unrequested specs/worktrees) | `ponytail` (smallest complete diff, verify after last edit) |
| **Large / multi-file (`>=3` files or `>=3` repeat edits) task** | `gauntlet` (`brainstorm → spec → worktree → test → PR`; enforced by `size-gate` hook outside `.worktrees/`, bypass with `quick`/`ponytail`) | `ponytail` applies *inside* implementation (clean minimal code, never skip `gauntlet` gates) |
| **Frontend / UI / UX / design task** | `impeccable` + `modern-web-guidance` (enforced by `fe-gate` hook before editing `.tsx/.jsx/.vue/.svelte/.html/.css/.astro`) | `ponytail` applies to code structure (reuse tokens/components, no bloated wrappers; never cut UI craft or required fallbacks) |
| **QA planning / Playwright E2E & API tests** | `qa-testing-mastery` (QA plan/EP/BVA/RTM/sign-off) + `software-testing-playwright` (Playwright UI/API/mocking/a11y) | `ponytail` applies to test code (lean, deterministic tests; no flaky abstractions) |
| **Code review / repo audit** | `open-code-review-delegate` (PR/diff) or `ponytail-review` / `ponytail-audit` | Backed by `agy-fast` (`batch_search` `git` + `text`) and `ast-grep` for callers & impact |

## 2. Unified Tool Routing (Strict Precedence)

| Need | Primary Tool | When to Use / Conflict Rule |
| :--- | :--- | :--- |
| AST-aware symbol lookup, callers, structural refactor | `ast-grep` | Zero-daemon Rust CLI via `run_command` when text grep is noisy; confirm cross-file types with the project typechecker (`tsc`, `pyright`, `go vet`). |
| Repo map, PR diff review, impact radius | `agy-fast` `batch_search` | Combine `git` (`diff --stat`) + `text` caller search with `ponytail-review` — always fresh from source, no stale graph. |
| `>=2` text/regex/glob/git searches | `agy-fast` `batch_search` | Pack all same-turn queries in 1 call (`<=8.8 KB`). |
| Large unknown file (`>800` lines) or `>=3` unknown files | `agy-fast` `quick_outline` | Then fetch exact line ranges via parallel `read_file`. |
| `1–2` files (`<=800` lines) or known line ranges | Built-in `read_file` | Parallel calls, zero cloud review. |
| Multi-hunk / multi-file edits or edit + inline verify | `agy-fast` `apply_edits` | Use for batch edits once targets are known; omit bounds on unique blocks; `bestEffort: true` for `>=3` files. |
| `>=2` independent checks (lint/typecheck/test) or noisy `>10 KB` output | `agy-fast` `run_checks` | Beats chaining inside `run_command` (runs concurrently, `outputMode: "compact"`). |
| Single short command or coupled `&&` pipeline | Built-in `run_command` | Auto-condensed by `rtk` `PreToolUse` hook (no conflict with `agy-fast` `SessionStart` hook). |

## 3. Verification & Context Hygiene

- Verify every non-trivial change with a targeted test, lint, or typecheck before reporting done.
- Respect multimodal cache hygiene: for `impeccable` screenshots, direct image reads are fine for `1–2` shots in `<150k`-token sessions; delegate bulk QA/screenshot audits or `>150k` sessions to a read-only subagent.
- Keep replies concise; end coding replies with what was skipped/not checked and any risk.
- Suggest `/compact` past ~150k context tokens.

# Personal Agent Harness (Conductor Rules)

Unified routing and conflict-resolution rules coordinating your 8-tool Antigravity stack (`agy-harness`, `agy-fast`, `code-review-graph`, `serena`, `rtk`, `ponytail`, `gauntlet`, `impeccable`).

## 1. Workflow & Scope Gate (No Rule Clashes)

| Task Type | Process Owner | Code Discipline |
| :--- | :--- | :--- |
| **Small / normal coding or bug fix** | `ponytail` (no unrequested specs/worktrees) | `ponytail` (smallest complete diff, check callers/tests) |
| **Large / architectural / multi-step task** | `gauntlet` (`brainstorm → spec → worktree → test → PR`) | `ponytail` applies *inside* implementation (clean minimal code, never skip `gauntlet` gates) |
| **Frontend / UI / UX / design task** | `impeccable` (owns visual craft, UX, accessibility) | `ponytail` applies to code structure (reuse tokens/components, no bloated wrappers; never cut UI craft) |
| **Code review / repo audit** | `ponytail-review` / `ponytail-audit` | Backed by `code-review-graph` for impact radius & affected flows |

## 2. Unified Tool Routing (Strict Precedence)

| Need | Primary Tool | When to Use / Conflict Rule |
| :--- | :--- | :--- |
| Repo map, impact radius, affected flows, PR diff review | `code-review-graph` | Use first when a graph exists or repo is large; for small targeted lookups without a graph, skip building and use `agy-fast` / `read_file`. Source always wins over stale graph. |
| Type-aware LSP symbol lookup, references, semantic rename | `serena` | Use when you need cross-file LSP precision instead of blind grep. |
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

# Personal Agent Harness (Conductor Rules)

Unified routing and workflow rules coordinating your installed Antigravity stack (`agy-fast`, `code-review-graph`, `serena`, `rtk`, `ponytail`, `gauntlet`, `impeccable`).

## 1. Workflow & Scope Gate

Pick the lightest workflow that fits the task:

- **Small / standard code change** → follow **Ponytail** discipline (smallest complete change, check callers/tests, zero unrequested abstractions).
- **Large / architectural / ambiguous multi-step change** → invoke **`gauntlet`** skill (`brainstorm → spec → worktree → implement → test → PR`).
- **Frontend / UI / UX / design system task** → invoke **`impeccable`** skill.
- **Code review / repo audit** → use **`ponytail-review`** or **`ponytail-audit`**, backed by **`code-review-graph`** for impact radius and affected flows.

## 2. Unified Tool Routing (No Overlap)

When multiple tools could do a job, follow this precedence:

| Need | Primary Tool | Fallback / Notes |
| :--- | :--- | :--- |
| Repo map, impact radius, affected flows, PR diff review | `code-review-graph` | Source wins if graph is stale; run `code-review-graph build` if missing |
| Exact LSP symbol lookup, references, semantic symbol edit | `serena` | Use for cross-file symbol precision instead of grepping blind |
| `>=2` text/regex/glob/git searches | `agy-fast` `batch_search` | Pack all same-turn queries in 1 call (`<=8.8 KB`) |
| Large unknown file (`>800` lines) or `>=3` unknown files | `agy-fast` `quick_outline` | Then fetch exact ranges via parallel `read_file` |
| `1–2` files (`<=800` lines) or known line ranges | Built-in `read_file` | Parallel calls, zero cloud review |
| `>=2` hunks, `>=2` files, or edit + inline verify | `agy-fast` `apply_edits` | Omit line bounds on unique blocks; `bestEffort: true` for `>=3` files |
| `>=2` checks or noisy (`>10 KB`) command | `agy-fast` `run_checks` | `outputMode: "compact"` default |
| Single short shell command | Built-in `run_command` | Output auto-condensed by `rtk` `PreToolUse` hook |

## 3. Verification & Hygiene

- Verify every non-trivial change with a targeted test, lint, or typecheck before reporting done.
- Keep replies concise; end coding replies with what was skipped/not checked and any risk.
- Suggest `/compact` past ~150k context tokens; delegate bulk screenshot/QA scans to read-only subagents.

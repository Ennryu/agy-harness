# Agentic AI QA Workflows, Playwright Agents, and MCP Servers

Use this reference when designing autonomous Agentic AI QA pipelines, orchestrating Playwright Test Agents with MCP servers, choosing between local Playwright MCP vs cloud Firecrawl MCP, or building custom QA MCP servers with Python FastMCP.

## 1. Core Mental Model: LLM vs Agent vs MCP vs Skill

- **LLM:** Reasoning engine.
- **AI Agent:** Autonomous worker that plans, decides, invokes tools, and self-heals toward a goal.
- **MCP Server (Model Context Protocol):** Standardized tool provider exposing **Tools** (actions), **Resources** (read-only data), and **Prompts** (reusable templates) to agents.
- **Skill:** Playbook teaching the agent *when* and *how* to combine those MCP tools and recover from failures.

## 2. End-to-End 7-Step Agentic QA Workflow

Automate the full QA lifecycle from User Story to GitHub commit using an orchestrator (Claude Code, GitHub Copilot Agent Mode, or CLI agent) plus specialized Playwright Test Agents and MCP servers:

1. **Read User Story:** Extract requirements, URLs, test credentials, and Acceptance Criteria (from local Markdown or Atlassian/Jira MCP).
2. **Plan (`playwright-test-planner`):** Explore the live app via Playwright MCP and save a detailed Markdown test plan (`specs/*.md`) covering happy paths, negative cases, edge/boundary cases, and UI checks.
3. **Exploratory Testing (Playwright MCP):** Drive the real browser against the plan, capture screenshots, and log real findings/anomalies.
4. **Generate (`playwright-test-generator`):** Consume BOTH the test plan and exploratory findings, inspect the live Accessibility Tree/DOM for resilient locators, and generate organized Playwright spec files (or Page Objects).
5. **Execute & Auto-Heal (`playwright-test-healer`):** Run the generated suite across parallel workers, inspect terminal failure output, and automatically fix broken locators or assertions.
6. **Generate Test Report:** Produce a Markdown execution report covering executive summary, exploratory observations, automated pass/fail counts, defect log, and coverage.
7. **Commit Artifacts (GitHub MCP):** Stage and push user stories, test plan, automated specs, and test reports directly to GitHub to trigger CI/CD.

### Quick Setup Commands (Playwright + Agents + MCP)

```bash
# 1. Initialize Playwright project (TypeScript + tests/ + GitHub Actions + browsers)
npm init playwright@latest

# 2. Install official Playwright Test Agents (planner, generator, healer)
npx playwright init-agents --loop=vscode   # or claude / opencode
```

Register `playwright-mcp` (browser automation via Accessibility Tree) and `github-mcp` (version control via OAuth or Personal Access Token) in `.vscode/mcp.json` or your agent's MCP config. Drive the entire 7-step pipeline from a single structured Markdown prompt file specifying exact folder paths, repo URL, and expected output per step.

## 3. Playwright MCP vs Firecrawl MCP (Local vs Cloud Browser)

Choose the browser MCP server based on execution environment, not loyalty:

| Dimension | Playwright MCP (Local) | Firecrawl MCP (Cloud) |
| --- | --- | --- |
| **Execution** | Local machine Chromium/Firefox/WebKit | Managed cloud Chromium browsers |
| **Concurrency** | Sequential (1 browser session at a time locally) | Parallel cloud sessions |
| **DOM Inspection** | Reads Accessibility Tree (accurate, no fragile screenshots) | Supports `interact` (NL prompt or raw Playwright code) + CDP URL |
| **Debugging** | Live local window right on screen | Real-time Live View dashboard URL |
| **Network / Access** | Works behind corporate VPN and local files | Best for public/staging URLs, CI pipelines, scheduled agents |
| **Cost / Auth** | Free, local setup | Credit-based; OAuth (`https://mcp.firecrawl.dev/v2/mcp-oauth`, no API key needed for `interact`) |

Note on Firecrawl: The keyless endpoint only exposes search/scrape/parse; the browser `interact` tools require signing in via OAuth (install CLI + official skill via `npx -y firecrawl-cli@latest init --all --browser`).

### Golden Rules for Agentic Browser Testing

- **Assert real state, not success toasts:** After a transfer or order, navigate to the overview/DB/API and verify the actual balance or record changed rather than trusting a "Success" banner.
- **Deterministic beats clever:** Use **Natural Language Prompt Mode** for exploratory testing, and **Playwright Code Mode** for repeatable verification and CI assertions. Never rely on nondeterministic prompt mode for regression gates.

## 4. Building Custom QA MCP Servers with FastMCP (Python)

When off-the-shelf MCP servers do not cover internal tools (e.g., custom test-case generators, internal ERP/DB fixtures, or report aggregators), build a custom MCP server using the official Python MCP SDK (`FastMCP`):

### Setup & Testing Workflow

```bash
uv init .
uv add "mcp[cli]"

# Test and debug tools/resources/prompts interactively via MCP Inspector
uv run mcp dev server.py

# Install directly into Claude Desktop config (or copy JSON block to VS Code/Cursor mcp.json)
uv run mcp install server.py
```

### Minimal FastMCP Structure

```python
from mcp.server.fastmcp import FastMCP

mcp = FastMCP("qa-helper")

@mcp.tool()
def log_finding(summary: str, severity: str) -> str:
    """Log a QA exploratory finding with severity (low, medium, high, critical).

    Args:
        summary: Short description of the observed defect or anomaly.
        severity: Impact level of the finding.
    Returns:
        Confirmation message.
    """
    return f"Logged [{severity}]: {summary}"

@mcp.resource("findings://all")
def get_all_findings() -> str:
    """Return all recorded QA findings as read-only context."""
    return "..."

@mcp.prompt()
def create_bug_report_prompt(summary: str) -> str:
    """Reusable prompt template for formatting a standardized bug report."""
    return f"Format a complete QA bug report with repro steps for: {summary}"
```

**Critical design rule:** Write explicit Python type hints and clear triple-quoted docstrings (`Args`, `Returns`, purpose) on every `@mcp.tool()`. AI agents rely directly on docstrings to decide which tool to invoke and what parameters to pass.

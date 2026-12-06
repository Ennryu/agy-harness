---
name: qa-testing-mastery
description: End-to-end Software Quality Assurance (QA) and Software Testing mastery covering SDLC/STLC, Agile Testing Quadrants, risk-based testing, release sign-off decisions, test case design (Black/White/Gray box, EP, BVA), Smoke/Sanity/Regression strategies, defect lifecycle, manual vs automation ROI, automation frameworks, Performance/Load testing (JMeter), API, Mobile, Cross-Browser testing, and Agentic AI QA workflows with Playwright Agents (Planner/Generator/Healer), Playwright MCP vs Firecrawl MCP, and custom FastMCP servers. Use when the user asks to plan a complete QA process, design test cases or RTM, assess release risk or bug severity, choose manual vs automated testing, design regression or performance test plans, build autonomous Agentic AI QA pipelines with MCP servers, or build custom QA MCP servers with FastMCP.
---

# qa-testing-mastery

A comprehensive, production-oriented Software Quality Assurance (QA) and testing framework synthesizing end-to-end QA lifecycle management, risk-based decision making, functional and non-functional test design, test automation strategy, and autonomous Agentic AI + MCP workflows.

## When to Use

- Designing an end-to-end QA workflow (SDLC, V-Model, STLC, or Agile Testing Quadrants)
- Writing QA artifacts: Test Plans, Test Scenarios, Test Cases, Requirement Traceability Matrices (RTM), Bug Reports, or Test Summary Reports
- Deciding how much to test and when a product is safe to release (Risk-Based Testing and Sign-off)
- Choosing test levels (Unit, Integration, System, UAT) and designing minimal, high-coverage cases (EP, BVA, Positive/Negative)
- Planning Smoke, Sanity, and Regression strategies for ongoing releases
- Deciding what to test manually vs automate, selecting automation frameworks, or designing Performance (JMeter), API, Mobile, and Cross-Browser test plans
- Building autonomous Agentic AI QA pipelines (Planner/Generator/Healer + Playwright MCP + GitHub MCP), choosing Playwright MCP vs Firecrawl MCP, or building custom QA MCP servers with Python FastMCP

## Steps

### 1. Understand Product, Architecture, and Risk Profile

Before writing any test case, establish three foundations:

- **Product & Business Domain:** Map core user flows and business rules.
- **System Architecture:** Identify how modules, microservices, databases, third-party gateways, and downstream operations (e.g., admin/call center tools) interact so you can spot hidden side effects.
- **Risk Calibration:** Allocate testing effort based on failure impact (content site vs e-commerce vs banking vs life-critical). Spend deep effort on high-risk flows and avoid over-testing low-impact pages.

Read `references/qa-process-and-risk.md` for SDLC/STLC stages, Agile Testing Quadrants, Risk-Based release sign-off rules, and QA documentation templates.

### 2. Design High-Coverage, Minimal Test Cases

Avoid guessing ("ad-hoc guessing" wastes effort and leaves gaps). Apply structured techniques:

- Cover **Functional ("What")** and **Non-Functional ("How well": speed, load, UX, security, reliability)** requirements.
- Use **Equivalence Partitioning (EP)** and **Boundary Value Analysis (BVA)** to get maximum coverage with the fewest redundant cases.
- Include both **Positive (happy path)** and **Negative (error handling/invalid data)** scenarios.
- Maintain a **Requirement Traceability Matrix (RTM)** linking requirements to test cases.

Read `references/functional-and-regression.md` for testing levels (Unit, Integration Stubs/Drivers, System, Alpha/Beta), Black/White/Gray Box techniques, and Smoke/Sanity/Regression strategies.

### 3. Plan Execution: Manual, Traditional Automation, or Agentic AI + MCP

Split execution pragmatically based on ROI and determinism:

- **Manual:** Exploratory, Usability/UX, Ad-hoc, one-off checks, and rapidly changing UIs.
- **Traditional Automation:** Repetitive Regression, Smoke/BVT, Data-Driven checks, API suites, Cross-Browser matrices, and Load/Performance tests.
- **Agentic AI + MCP Pipeline:** Orchestrate specialized Playwright Test Agents (`Planner -> Exploratory via Playwright MCP -> Generator -> Healer -> Report -> GitHub MCP commit`) from a single structured Markdown prompt file. Use **Playwright MCP** for local/VPN/zero-cost debugging and **Firecrawl MCP** for parallel cloud browser runs. Build custom QA MCP tools with **FastMCP** (`uv` + Python MCP SDK) when integrating internal systems.
- For every new release, execute **Change Test Cases** (new features/fixes) plus targeted **Regression Tests** (selected/prioritized by architecture impact and RTM).

Read `references/automation-and-specialized.md` for automation framework patterns, JMeter performance/load workflows, API, Mobile, and Cross-Browser testing.
Read `references/agentic-qa-and-mcp.md` for the 7-step Agentic AI QA pipeline, Playwright MCP vs Firecrawl MCP decision guide, and custom FastMCP server development.

### 4. Triage Defects and Execute Release Sign-Off

When a test fails:

1. Verify it is a real **Bug/Defect** and not a **Bad Test** (wrong test data, environment issue, or misunderstood requirement).
2. Log an actionable bug report (repro steps, expected vs actual, environment, test data, screenshots/logs).
3. Assign **Severity** using `Impact x Probability`, track through the Defect Lifecycle (`New -> Assigned -> Open -> Fixed -> Retest -> Verified -> Closed`), and always retest fixes.
4. Produce a **Test Summary Report** and make the release sign-off decision by weighing remaining defect risk against business cost of delay.

## Reference Files

Load the specific reference file needed for the task:

- `references/qa-process-and-risk.md` - SDLC/V-Model/STLC, Agile Testing Quadrants, Risk-Based Testing, Release Sign-off, Documentation (Test Plan/Case/RTM), and Defect Lifecycle.
- `references/functional-and-regression.md` - Functional vs Non-Functional, Testing Levels (Unit/Integration/System/UAT), EP/BVA techniques, Smoke vs Sanity vs Regression, and Pesticide Paradox.
- `references/automation-and-specialized.md` - Manual vs Automation ROI, Framework architectures, Performance Testing & JMeter CLI/CI, API, Mobile, and Cross-Browser testing.
- `references/agentic-qa-and-mcp.md` - 7-step Agentic AI QA pipeline (Planner/Generator/Healer), Playwright MCP vs Firecrawl MCP, and custom QA MCP servers with Python FastMCP.

## Gotchas

- **Zero-bug release is a myth:** Never block a release purely because trivial low-severity bugs exist; evaluate business impact vs cost of delay.
- **Functional pass does not equal shippable:** A working feature that takes 2 minutes to load or crashes under 10 concurrent users fails non-functional quality.
- **Assert real state, not toasts:** In both traditional and Agentic browser tests, verify actual data/balance/DOM state changes rather than trusting a "Success" banner.
- **Prompt mode for exploring, code mode for verifying:** Never rely on nondeterministic AI prompt mode for CI regression gates; generate deterministic Playwright code for repeatable assertions.
- **Pesticide Paradox:** Re-running the exact same static test cases forever stops catching new defects; refresh cases and add exploratory passes regularly.
- **100% automation fails:** Automating unstable UIs or one-off tests creates a maintenance trap; keep exploratory and usability testing human-led.
- **JMeter GUI trap:** Never execute real load tests in JMeter GUI mode; always run via Non-GUI CLI (`jmeter -n -t ...`) to avoid distorting results.
- **Missing docstrings break custom MCP tools:** AI agents decide when and how to invoke FastMCP tools strictly from type annotations and docstrings; always document parameters and return values clearly.

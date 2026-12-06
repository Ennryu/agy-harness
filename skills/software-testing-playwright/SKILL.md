---
name: software-testing-playwright
description: Design software testing strategies and write production-grade automated tests using Playwright (E2E, API, network mocking, edge cases, XSS checks, accessibility) or AI-powered natural language testing workflows. Use when the user asks to plan a test strategy, apply the Testing Pyramid or TDD, write or debug Playwright tests, choose locators, mock APIs with page.route, test edge cases or accessibility (WCAG/axe-core), refactor to Page Object Model, or author natural language test plans for AI testing agents like KaneAI.
---

# software-testing-playwright

A complete, practical software testing workflow synthesized from modern QA fundamentals, Playwright automation (UI + API), advanced resilience testing (edge cases, network mocking, accessibility), and AI-powered natural language testing.

## When to Use

- Designing a test strategy or deciding between Unit, Integration, and E2E tests
- Writing, structuring, or debugging Playwright E2E and direct API tests
- Choosing resilient locators or refactoring flaky UI tests into Page Object Model (POM)
- Adding edge-case, basic security (XSS), network mocking, or accessibility (a11y) tests
- Authoring plain-English test plans for AI testing tools (such as KaneAI) or deciding when to use coded tests vs AI tests

## Steps

### 1. Define Scope with the Testing Pyramid

Match the test type to the risk so the suite stays fast and maintainable:

- **Unit tests (base, most tests):** Pure functions, calculations, and isolated logic. Fast (milliseconds) and precise.
- **Integration tests (middle, moderate count):** API endpoints, database reads/writes, and service boundaries.
- **E2E tests (top, fewest tests):** Critical end-to-end user journeys in a real browser (login, search, cart, checkout).

Focus testing effort on four priorities in order:

1. **Happy path:** Primary user flows work as expected.
2. **Business-critical flows:** Features where bugs cause revenue loss, data corruption, or broken access.
3. **Error handling:** Invalid inputs, failed requests, and graceful user feedback.
4. **Edge cases:** Empty inputs, whitespace, special characters, rapid clicks, and invalid state transitions.

### 2. Choose Coded Playwright vs AI-Powered Testing

Pick the right execution approach (or combine both):

- **Use Playwright code** when you need precise assertions, complex edge cases, network mocking, API validation, accessibility audits, or version-controlled tests inside the repo.
- **Use AI-powered testing (e.g., KaneAI)** when prototyping tests quickly, enabling non-developers (PMs/QA) to author plain-English tests, reducing selector maintenance via auto-healing, or scaling cross-browser runs.

For detailed comparison, TDD workflow, and natural language test authoring, read `references/ai-testing-and-strategy.md`.

### 3. Implement Core Playwright Tests (UI and API)

Follow the standard clean-slate pattern for every test file:

- Group related tests with `test.describe()` and reset app state in `test.beforeEach()` so every test is independent and can run in any order.
- Name tests clearly with behavior and expected outcome (e.g., `should display error when passwords do not match`).
- Structure UI tests using **Action -> Immediate Feedback -> State Change** (e.g., click Add to Cart -> verify toast message -> verify cart badge count).
- Prefer stable locators: IDs and `data-testid` or ARIA roles first; avoid brittle CSS chains tied to layout structure.
- Combine UI tests with direct Playwright API tests (`request.get` / `request.post`) for fast backend verification.

Read `references/playwright-core-api.md` for complete config templates, locator hierarchy, UI/API code patterns, Page Object Model, and debugging commands.

### 4. Harden Coverage (Edge Cases, Mocking, Accessibility)

Upgrade from basic happy-path tests to production-grade coverage:

- **Edge cases & security:** Test empty submissions, whitespace-only queries, nonsense strings, `<script>` XSS payloads, duplicate clicks, and blocked invalid flows (like checking out with an empty cart).
- **Network mocking:** Use `page.route()` to simulate 500 server failures, slow networks (artificial delay for loading states), custom JSON states (out-of-stock), or selective HTTP method failures (mock POST while allowing GET).
- **Accessibility:** Verify image `alt` attributes, form input labels, logical heading hierarchy (no skipped levels like H1 to H3), keyboard Tab reachability, and automated WCAG checks with `@axe-core/playwright`.

Read `references/advanced-edge-mocking-a11y.md` for exact Playwright patterns and checklists.

### 5. Verify and Integrate into CI/CD

Before marking a test suite complete, verify:

1. Tests pass across target browsers (`npx playwright test`) and produce a clean HTML report (`npx playwright show-report`).
2. Failures capture screenshots, videos, or traces for debugging.
3. No test depends on the execution order or leftover state of another test.
4. The suite is wired to run automatically on every code change in CI/CD (GitHub Actions, Jenkins, etc.).

## Reference Files

Load the relevant reference file when executing specialized parts of this workflow:

- `references/playwright-core-api.md` - Playwright config, test anatomy, locator priority, UI/API patterns, Page Object Model, and debugging CLI commands.
- `references/advanced-edge-mocking-a11y.md` - Edge case matrix, XSS checks, `page.route()` mocking patterns, and accessibility (a11y) tests.
- `references/ai-testing-and-strategy.md` - Testing Pyramid, TDD cycle, Traditional vs AI testing decision guide, natural language test authoring, and local tunneling with `cloudflared`.

## Gotchas

- **Brittle selectors break on UI redesigns:** Avoid deep CSS paths like `div > ul > li:nth-child(3)`. Use `data-testid`, IDs, or accessible roles (`getByRole`).
- **Hardcoded `waitForTimeout` causes flakiness:** Prefer Playwright's built-in auto-waiting assertions (`expect(locator).toBeVisible()`, `toHaveCount()`) over fixed sleeps unless simulating network delays.
- **Over-mocking hides real bugs:** Do not mock the real API when your goal is to verify backend integration. Reserve mocking for hard-to-reproduce errors, slow/costly third-party APIs, and deterministic edge-case payloads.
- **Automation does not replace human judgment:** Automated suites catch regressions; humans are still required for exploratory testing, usability, and deep security audits.

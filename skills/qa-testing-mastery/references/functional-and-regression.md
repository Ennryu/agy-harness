# Functional Testing Levels, Techniques, Smoke, Sanity, and Regression

Use this reference when designing test cases, choosing black-box/white-box techniques, structuring integration tests, or planning smoke, sanity, and regression suites.

## 1. Functional vs Non-Functional Core Split

- **Functional Testing ("What"):** Verifies *what* the system does against requirements (login, search, add to cart, checkout, calculations).
- **Non-Functional Testing ("How well"):** Verifies *how well* the system performs (speed, concurrency/load, usability/UX, security, reliability, compatibility). A feature that passes functionally (login succeeds) still fails non-functionally if it takes 2 minutes to load.

## 2. Testing Levels (Bottom to Top)

1. **Unit Testing:** Tests the smallest isolated piece of code (function, method, class). Usually White Box and written by developers. Fast, precise, and enables safe refactoring.
2. **Integration Testing:** Verifies data flow and communication between combined modules (API + DB, Login + Search personalization, Payment Gateway). Approaches:
   - **Big Bang:** Combine all modules at once (hard to isolate root cause).
   - **Top-Down:** Test high-level modules first; simulate missing lower modules with **Stubs**.
   - **Bottom-Up:** Test low-level modules first; simulate missing calling modules with **Drivers**.
   - **Sandwich / Hybrid:** Combine top-down and bottom-up for large systems.
3. **System Testing:** Tests the complete, fully integrated application end-to-end against both functional and non-functional requirements.
4. **Acceptance Testing (UAT):** Validates readiness for real users and business workflows.
   - **Alpha Testing:** Internal testing by team/QA in a controlled environment before external release.
   - **Beta Testing:** Real-world testing by external end users in production-like environments.

## 3. Test Design Techniques

- **Black-Box Testing (Specification-based, no code knowledge):**
  - **Equivalence Partitioning (EP):** Divide input data into valid and invalid partitions; test one representative value per partition to cut redundant cases.
  - **Boundary Value Analysis (BVA):** Test at the edges of valid/invalid ranges (`min-1`, `min`, `min+1`, `max-1`, `max`, `max+1`), where most defects hide.
  - **Decision Table & State Transition Testing:** Map combinations of rules/conditions and valid/invalid state changes.
- **White-Box Testing (Structure-based, full code knowledge):** Statement coverage, branch/decision coverage, path coverage, control-flow and data-flow testing.
- **Gray-Box Testing:** Partial knowledge of internal architecture/database/APIs combined with black-box UI testing.
- **Positive vs Negative Testing:**
  - **Positive:** Valid inputs confirm the system meets expected behavior.
  - **Negative:** Invalid/unexpected inputs confirm the system handles errors gracefully without crashing.

## 4. Smoke vs Sanity vs Regression Testing

| Type | Trigger | Scope | Depth | Typical Execution |
| --- | --- | --- | --- | --- |
| **Smoke Testing (BVT)** | New build delivered | Wide (all critical core flows) | Shallow | Automated or quick manual; Dev or QA |
| **Sanity Testing** | Minor change or bug fix | Narrow (changed area + direct neighbors) | Deep | Unscripted/fast manual by QA |
| **Regression Testing** | New features, fixes, config/DB updates | Broad (existing untouched features) | Thorough | Automated suite prioritized by risk |

## 5. Change Test Cases vs Regression Testing Strategy

Every release after v1.0 requires two test sets:

1. **Change Test Cases:** Test newly added features or bug fixes directly.
2. **Regression Test Cases:** Verify that changes did not introduce unintended side effects into existing features (e.g., updating Login breaks personalized Search or pre-filled Checkout).

### Regression Selection Techniques

Running 100% of all historical test cases every time is often too slow. Choose the right strategy:

- **Retest-All:** Re-run every test (safe for major rewrites, expensive).
- **Regression Test Selection:** Use architecture knowledge and the RTM to run only tests linked to modified and dependent modules.
- **Test Case Prioritization:** Run high-business-impact, frequently used, and historically bug-prone cases first.
- **Hybrid:** Combine selection + prioritization.

## 6. Key Testing Principles & Pitfalls

- **Pesticide Paradox:** Running the exact same test cases repeatedly stops finding new bugs. Periodically review, update, and add new edge cases.
- **Defect Cascading:** One undetected bug triggers downstream failures in other modules, making root cause hard to trace.
- **Exhaustive Testing is Impossible:** Use risk analysis, EP, and BVA instead of trying to test every permutation.
- **When to Stop Testing:** Stop when exit criteria are met (target coverage/pass rate reached, critical/high bugs closed, bug discovery rate flattens, or agreed deadline/budget reached with risk sign-off).

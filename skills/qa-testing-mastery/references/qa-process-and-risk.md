# QA Process, Risk Management, Documentation, and Defect Lifecycle

Use this reference for SDLC/STLC planning, Agile testing strategy, risk-based prioritization, release sign-off decisions, QA documentation, and defect triage.

## 1. SDLC, V-Model, and Verification vs Validation

- **Verification (Static Testing):** Checking documents, requirements, designs, and code WITHOUT executing the program (reviews, walkthroughs, inspections). Answers: "Are we building the product right?"
- **Validation (Dynamic Testing):** Executing the software with functional and non-functional tests. Answers: "Are we building the right product?"
- **V-Model Mapping:** Pair every development phase with its matching test level early:
  - Business Requirements -> Acceptance Testing (UAT)
  - System Specification -> System Testing
  - Architecture / High-Level Design -> Integration Testing
  - Module / Low-Level Design -> Unit Testing

## 2. Software Testing Life Cycle (STLC)

1. **Requirement Analysis:** Identify testable requirements, clarify gaps with stakeholders, and understand both product features and system architecture (microservices, data flow, downstream ops like call center/back-office).
2. **Test Planning:** Define scope, strategy, resources, environments, schedule, and exit criteria.
3. **Test Case Development:** Design minimum test cases for maximum coverage using formal testing techniques rather than guessing.
4. **Test Environment Setup:** Prepare hardware, software, test data, and network conditions (test bed).
5. **Test Execution:** Run tests (manual or automated), record pass/fail, log defects, and retest fixes.
6. **Test Cycle Closure:** Generate Test Summary Report, evaluate quality against risk, and execute release sign-off.

## 3. Agile Testing & The 4 Agile Testing Quadrants

Agile testing is a continuous, whole-team activity (developers, testers, and business analysts collaborate from day one with short feedback loops, BDD/ATDD, and exploratory sessions).

| Quadrant | Orientation | Purpose | Typical Tests |
| --- | --- | --- | --- |
| **Q1** | Technology-facing, Supporting Team | Guide development & internal quality | Unit tests, Component tests (Automated) |
| **Q2** | Business-facing, Supporting Team | Verify business behavior & stories | Functional tests, BDD/Examples, Prototypes (Auto + Manual) |
| **Q3** | Business-facing, Critiquing Product | Evaluate real user experience | Exploratory, Usability, UAT, Alpha/Beta (Manual) |
| **Q4** | Technology-facing, Critiquing Product | Evaluate non-functional attributes | Performance, Load, Stress, Security, Reliability (Tools) |

## 4. Risk-Based Testing & Real-World Release Decisions

No real-world software is 100% bug-free. Testing is **Risk Management** (typically 25% to 50% of project effort/budget depending on domain criticality):

- **Calibrate effort by domain impact:**
  - Low impact (informational/content sites): Lean test suite; avoid wasting days over-testing low-risk pages like Contact Us.
  - Medium-high impact (e-commerce): Focus heavily on search, cart, pricing, and checkout.
  - High impact (banking, trading, payments): Deep coverage, strict regression, and security checks.
  - Life-critical (medical devices, aviation, aerospace): Maximum rigor (40% to 50%+ of total project effort).
- **Release Sign-off Trade-off:** Evaluate remaining bugs by quantifying **Business Cost of Delay vs Cost of Bug Impact** (and legal/compliance risk). Never ship bugs that violate laws or cause catastrophic loss; for minor/low-severity defects, shipping on schedule while prioritizing hotfixes may be the right business call.

## 5. Core QA Documentation

- **Test Plan:** Master document covering scope, test types, schedule, environment, roles, risks, and entry/exit criteria.
- **Test Scenario:** High-level one-line statement of *what* to test (e.g., "Verify user login functionality").
- **Test Case:** Detailed execution blueprint containing `Test Case ID`, `Objective`, `Preconditions`, `Test Steps`, `Test Data`, and `Expected Result`.
- **Requirement Traceability Matrix (RTM):** Table mapping every Requirement ID to its Test Case IDs to prove coverage and identify impacted tests when requirements change.
- **Test Summary Report:** Final tally of total cases, executed, passed, failed, defects logged/fixed/remaining by severity, and sign-off status.

## 6. Defect / Bug Lifecycle & Severity Triage

### Terminology

- **Error / Mistake:** Human action by a developer that produces an incorrect result.
- **Bug:** Coding flaw found during development/testing before release.
- **Defect:** Variance between expected and actual behavior (especially when discovered in/near production).

### Lifecycle States

`New -> Assigned -> Open -> Fixed -> Pending Retest -> Retest -> Verified -> Closed`

Branch states: `Reopened` (fix failed retest), `Rejected` (not a valid bug), `Duplicate` (already logged), `Deferred` (postponed to future release).

### Good Bug Report Essentials

Always include: clear title, exact steps to reproduce, expected vs actual result, environment (OS, browser/device, app version), test data/account used, and evidence (screenshots, recordings, logs).

### Severity Formula

Assess **Bug Severity** using two dimensions: **Impact (how severe the damage is) x Probability (how likely real users are to hit it)**. A crash requiring 30 bizarre steps may rank lower than a calculation error on the main checkout screen. Also distinguish genuine bugs from **Bad Tests** (wrong test data, misunderstood requirement, or broken test environment).

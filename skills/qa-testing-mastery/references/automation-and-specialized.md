# Automation Strategy, Performance (JMeter), API, Mobile, and Cross-Browser Testing

Use this reference when deciding between manual and automated testing, selecting automation frameworks/tools, or designing performance, API, mobile, and cross-browser test suites.

## 1. Manual vs Automation Testing (ROI & Decision Matrix)

Automation replaces **Test Execution**, not QA thinking. 100% automation is impossible and counterproductive.

- **Use Manual Testing when:**
  - Running Exploratory, Usability/UX, or Ad-hoc testing (requires human intuition and empathy).
  - The UI or requirements are still unstable and changing rapidly.
  - A test will only be executed once or twice (writing scripts takes longer than clicking manually).
  - Evaluating visual polish, layout feel, or complex physical/real-world conditions.
- **Use Automation Testing when:**
  - Tests must run repeatedly across releases (Regression, Smoke, Build Verification).
  - Testing large data sets (Data-Driven forms/calculations).
  - Running Performance, Load, or Stress tests (simulating thousands of concurrent users).
  - Running Cross-Browser or Cross-Platform matrices in parallel (24/7 execution).

### Automation Process Steps

1. Select the right tool (platform compatibility, team skills, maintenance cost, CI/CD support, budget/open-source vs vendor).
2. Define automation scope (high-ROI, stable, business-critical, repetitive flows).
3. Plan, design, and build modular, independent scripts (avoid giant monolithic scripts).
4. Execute tests (directly or via CI/CD) and generate automated logs/screenshots/reports.
5. Maintain scripts continuously as features evolve.

### Automation Framework Patterns

- **Linear (Record & Playback):** Fast to start, high maintenance; suitable only for tiny prototypes.
- **Modular:** Split application into independent reusable page/feature modules.
- **Data-Driven:** Separate test logic from external test data (CSV, Excel, JSON, DB).
- **Keyword-Driven:** Map high-level action keywords to code functions so non-coders can compose tests.
- **Hybrid:** Combine Modular + Data-Driven + Keyword-Driven (industry standard for scalable suites).

## 2. Performance Testing & Apache JMeter Workflow

Performance testing evaluates **speed, stability, scalability, and resource usage** under workload.

### Performance Test Types

- **Load Testing:** Measure behavior under expected real-world concurrent user load.
- **Stress Testing:** Push load beyond normal capacity to find the breaking point and verify graceful recovery.
- **Spike Testing:** Apply sudden, extreme bursts of traffic (e.g., flash sales).
- **Endurance / Soak Testing:** Sustain normal load over a long duration to catch memory leaks or degradation.
- **Volume Testing:** Test system behavior with massive database/data volumes.
- **Scalability Testing:** Measure how effectively the system scales up/out as load increases.

### Key Performance Metrics & Common Mistakes

- Track: Response Time (avg & percentiles), Throughput (requests/sec), Error Rate %, Concurrent Users, CPU/Memory/Disk/Network utilization.
- Avoid: Testing in an environment that does not mirror production, ignoring think time/timers, running tests too briefly to spot leaks, or using unrealistic static test data.
- **Performance Testing vs Performance Engineering:** Testing finds bottlenecks; Engineering profiles code/DB/infra and tunes hardware/software to fix the root cause.

### Apache JMeter Best Practices

- Core elements execution order: `Config Elements -> Pre-Processors -> Timers -> Samplers -> Post-Processors -> Assertions -> Listeners`.
- Use GUI mode ONLY for creating and debugging `.jmx` Test Plans.
- Always run actual load tests in **Non-GUI CLI mode** and generate HTML dashboards:

```bash
jmeter -n -t path/to/test_plan.jmx -l path/to/results.jtl -e -o path/to/html_report
```

- Integrate JMeter into CI/CD (e.g., Jenkins Performance Plugin) to track response-time and error-rate trends across builds, and use Master-Slave distributed testing for very high concurrency.

## 3. API Testing

API testing validates the **business logic layer** directly without UI overhead (faster, language-independent, catches backend bugs early):

- Verify HTTP status codes (200/201/400/401/403/404/500), response headers, JSON/XML schema, payload accuracy, response latency, authentication/authorization, and negative/malformed requests.
- Chain multi-step API workflows (e.g., Authenticate -> Create Resource -> Fetch & Assert -> Cleanup).

## 4. Mobile & Cross-Browser Testing

- **Mobile App Types:** Native (OS-specific, best performance/hardware access), Mobile Web (browser-based, no install), Hybrid (web wrapper inside native container).
- **Mobile Testing Challenges:** Device/OS/screen-size fragmentation, varying network conditions (3G/4G/5G/offline), battery/interruptions (calls, notifications), and install/upgrade/uninstall flows. Use tools like Appium for cross-platform iOS/Android automation.
- **Cross-Browser Testing:** Validate layout, responsiveness, and functionality across target OS/browser combinations (Chrome, Firefox, Safari, Edge, mobile browsers) using cloud device/browser matrices and screenshot comparison to prevent losing users on secondary browsers.

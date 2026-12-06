# Advanced Testing: Edge Cases, Network Mocking, and Accessibility

Use this reference to harden test suites beyond happy paths by covering unexpected user inputs, backend failures, slow networks, and accessibility compliance.

## 1. Edge Cases and Basic Security (XSS) Checklist

Real users submit unexpected inputs. Cover these scenarios systematically:

- **Empty input submission:** Submit search or forms with nothing entered (verify graceful fallback or validation, never a crash).
- **Whitespace-only input:** Enter `"   "` and verify it is trimmed or handled cleanly.
- **Nonsense / zero-result queries:** Enter random strings (e.g., `"xyznonexistent123"`) and assert zero cards plus a clear empty state.
- **Special characters and XSS check:** Enter payloads like `<script>alert('xss')</script>` into search/input fields. Assert that no script executes, no alert triggers, and the page remains intact and escaped.
- **Rapid or repeated actions:** Click Add to Cart or Submit multiple times to catch duplicate charges or race conditions.
- **Invalid state transitions:** Attempt restricted actions (e.g., submitting checkout with an empty cart) and assert the error toast/block appears.

## 2. Network Mocking with `page.route()`

Intercept network requests to test scenarios that are difficult, slow, or dangerous to reproduce against a live backend.

### Simulate 500 Server Error

```javascript
await page.route('**/api/products', async (route) => {
  await route.fulfill({
    status: 500,
    contentType: 'application/json',
    body: JSON.stringify({ error: 'Internal Server Error' }),
  });
});
await page.goto('/');
// Assert graceful empty/error UI instead of a blank crash
await expect(page.locator('.product-card')).toHaveCount(0);
```

### Simulate Slow Network (Loading State Verification)

```javascript
await page.route('**/api/products', async (route) => {
  await new Promise((resolve) => setTimeout(resolve, 3000));
  await route.continue();
});
await page.goto('/');
// Verify app stays interactive/shows loading indicator, then renders products
await expect(page.locator('.product-card').first()).toBeVisible({ timeout: 5000 });
```

### Return Custom Edge-Case Payload (Out of Stock)

```javascript
await page.route('**/api/products', async (route) => {
  await route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify([
      { id: 1, name: 'Wireless Headphones', price: 99, stock: 0 },
    ]),
  });
});
await page.goto('/');
await expect(page.locator('.product-card')).toContainText(/out of stock/i);
```

### Selective Method Mocking (Mock POST, Allow GET)

```javascript
await page.route('**/api/cart', async (route) => {
  if (route.request().method() === 'POST') {
    await route.fulfill({ status: 500, body: JSON.stringify({ error: 'Failed to add' }) });
  } else {
    await route.continue();
  }
});
```

### When to Mock vs When Not to Mock

- **Mock when:** Testing error states (500/429/timeout), testing slow/flaky/paid third-party APIs, or forcing exact data states (zero stock, empty history) without mutating the database.
- **Do NOT mock when:** Verifying that the real backend API contract actually works (use integration/API tests instead) or when mocking removes the very behavior the test is meant to prove.

## 3. Accessibility (a11y) Testing

Verify that users relying on screen readers or keyboards can use the application:

1. **Image alt text:** Every `<img>` must have a non-empty `alt` attribute (unless explicitly decorative with `alt=""` and `role="presentation"`).
2. **Form labels:** Every `<input>`, `<select>`, and `<textarea>` must be linked to a `<label>` or have `aria-label` / `aria-labelledby`.
3. **Heading hierarchy:** Headings (`h1` to `h6`) must follow logical order without skipping levels (e.g., do not jump from `h1` directly to `h3`).
4. **Keyboard navigation:** Interactive elements (links, buttons, inputs) must be reachable via `page.keyboard.press('Tab')` and operable with Enter/Space.

### Automated WCAG Auditing with Axe Core

For comprehensive WCAG scans inside Playwright, integrate `@axe-core/playwright`:

```javascript
import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

test('homepage should have no detectable accessibility violations', async ({ page }) => {
  await page.goto('/');
  const results = await new AxeBuilder({ page }).analyze();
  expect(results.violations).toEqual([]);
});
```

Complementary CLI/CI auditing tools include Lighthouse CI and Pa11y.

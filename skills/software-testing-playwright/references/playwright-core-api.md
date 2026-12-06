# Playwright Core UI, API, POM, and Debugging Reference

Use this reference when setting up Playwright, writing UI or API tests, organizing large suites with Page Object Model, or debugging failing tests.

## 1. Playwright Configuration Essentials

Configure `playwright.config.js` to handle multi-browser coverage, local server startup, and failure diagnostics automatically:

- **Test directory:** Point `testDir` to your test folder (e.g., `./tests`).
- **Cross-browser projects:** Include `chromium`, `firefox`, `webkit`, plus mobile viewports (`Mobile Chrome`, `Mobile Safari`) when responsive behavior matters.
- **Diagnostics on failure:** Enable `screenshot: 'only-on-failure'` and `video: 'retain-on-failure'` (or `trace: 'on-first-retry'`) so CI failures are immediately debuggable.
- **Local webServer:** Configure `webServer` to auto-start the app before running tests.

## 2. Standard Test Anatomy

Every test file should enforce isolation with `test.describe` and `test.beforeEach`:

```javascript
import { test, expect } from '@playwright/test';

test.describe('Shopping Cart', () => {
  test.beforeEach(async ({ page }) => {
    // Reset state (e.g., clear cart/storage) and navigate to a clean entry point
    await page.goto('/');
  });

  test('should add item to cart and update badge count', async ({ page }) => {
    // 1. Action
    await page.locator('.product-card').first().getByRole('button', { name: 'Add to Cart' }).click();

    // 2. Immediate Feedback
    await expect(page.locator('.toast')).toContainText('Added to cart');

    // 3. State Change
    await expect(page.locator('#cart-count')).toHaveText('1');
  });
});
```

## 3. Strategic Locator Priority

Choose locators from most resilient to least resilient:

1. **IDs and `data-testid`:** `page.locator('#search-input')` or `page.getByTestId('submit-order')`
2. **Accessible Roles & Labels:** `page.getByRole('button', { name: 'Login' })`, `page.getByLabel('Email')`
3. **Text & Placeholders:** `page.getByText('Add to Cart')`, `page.getByPlaceholder('Search products...')`
4. **Semantic CSS classes (last resort):** `page.locator('.product-card')`

Avoid layout-dependent CSS paths that break when styling or DOM nesting changes.

## 4. Form, Validation, and Multi-Step E2E Flows

Always test both the happy path and validation/error handling:

- Use `fill()` for text inputs, `selectOption()` for dropdowns, and `click()` for buttons/checkboxes.
- Verify redirect URLs (`await expect(page).toHaveURL(/\/dashboard/)`) and visible confirmation states.
- Write dedicated negative tests (e.g., mismatched passwords, missing required fields) asserting that error messages are visible and accurate.

## 5. Direct API Testing with Playwright

Playwright's `request` fixture tests backend endpoints directly without browser overhead. Combine API tests with UI tests for faster, broader coverage:

```javascript
import { test, expect } from '@playwright/test';

test.describe('Products & Cart API', () => {
  test('GET /api/products returns product list', async ({ request }) => {
    const response = await request.get('/api/products');
    expect(response.ok()).toBeTruthy();
    expect(response.status()).toBe(200);

    const products = await response.json();
    expect(Array.isArray(products)).toBeTruthy();
    expect(products.length).toBeGreaterThan(0);
  });

  test('POST /api/cart adds an item', async ({ request }) => {
    const response = await request.post('/api/cart', {
      data: { productId: 1, quantity: 2 },
    });
    expect(response.status()).toBe(200);

    const body = await response.json();
    expect(body.items).toContainEqual(expect.objectContaining({ productId: 1, quantity: 2 }));
  });
});
```

## 6. Page Object Model (POM) for Larger Suites

When multiple tests interact with the same page, encapsulate locators and actions in a page class so UI changes only require updating one file:

```javascript
export class SearchPage {
  constructor(page) {
    this.page = page;
    this.searchInput = page.locator('#search-input');
    this.searchButton = page.locator('#search-button');
    this.productCards = page.locator('.product-card');
  }

  async searchFor(term) {
    await this.searchInput.fill(term);
    await this.searchButton.click();
  }
}
```

## 7. Running and Debugging Commands

Use targeted CLI flags during development and triage:

- **Install browsers (first time):** `npx playwright install`
- **Run full suite (headless):** `npx playwright test`
- **Watch browser live (headed mode):** `npx playwright test --headed`
- **Interactive UI Mode (step-by-step inspection):** `npx playwright test --ui`
- **Run a single spec file:** `npx playwright test tests/cart.spec.js`
- **Run tests matching a name pattern:** `npx playwright test -g "login"`
- **Open HTML test report:** `npx playwright show-report`

When inspecting a failure in the HTML report, check in order: expected vs received diff, call log, failing test step, screenshot/video, and the generated error-context markdown.

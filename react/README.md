# Bandwidth Monitor React UI

This directory contains the React-based user interface for the **bwmon** project. All instructions below apply only to the UI/frontend part. For backend or server-side setup, see the main project README.

This project was bootstrapped with [VITE](https://vite.dev/).

- [Getting Started](https://vite.dev/guide)
- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react/README.md) is used with [Emotion](https://emotion.sh/) (the Emotion Babel plugin is applied for production builds only)

## Tech Stack

- React (functional components and hooks), TypeScript (strict)
- [Material UI](https://mui.com/) and [ApexCharts](https://apexcharts.com/)
- React Router (`HashRouter`), [Luxon](https://moment.github.io/luxon/) for dates
- PWA via `vite-plugin-pwa` (auto-updating service worker)
- Vitest + Testing Library (unit), Playwright (E2E), Stryker (mutation)

## Project Structure

```
src/
  components/   # Reusable UI components
  features/     # Feature modules (byuser, bymonth, byyear)
  hooks/        # Shared custom hooks (prefixed with "Use")
  services/     # Data layer (API, Usage, Data)
  utils/        # Utilities
  menu/         # Menu/route configuration
e2e/            # Playwright E2E tests
reports/        # Generated coverage, mutation, E2E, duplication and bundle reports
```

The app is served under the `/bwmon/` base path.

## Prerequisites

- [Node.js](https://nodejs.org/) (version 26 recommended; this is the version used in CI)
- [npm](https://www.npmjs.com/) (comes with Node.js)

## Installation

Install dependencies before running or building the UI:

```bash
npm install
```

## Usage

### Development

Start the Vite development server:

```bash
npm start
```

Then open [http://localhost:3000](http://localhost:3000) in your browser. Use `npm run serve` to preview a production build with Vite.

### Production Build

Build the optimized production bundle:

```bash
npm run build
```

The output will be in the `build` folder. To preview the build locally, you can use a static server such as [serve](https://www.npmjs.com/package/serve):

```bash
npm install -g serve
serve build
```

## Testing & Quality

### Run all tests interactively (UI/unit tests)

```bash
npm test
```

### Run all tests once

```bash
npm run test:once
```

### Run all tests with coverage

```bash
npm run test:coverage
```

- Coverage report: [reports/coverage/lcov-report/index.html](reports/coverage/lcov-report/index.html)
- 100% coverage (branches, functions, lines, statements) is enforced

`npm run test:CI` runs the same coverage run without file parallelism (used in CI).

### Run Playwright end-to-end tests (UI E2E)

First time only, install the browsers: `npx playwright install`.

```bash
npm run test:e2e
```

- Starts the dev server automatically (`npm run start`)
- Playwright report: [reports/playwright/html/index.html](reports/playwright/html/index.html)

### Run mutation tests

```bash
npm run test:mutation
```

- Mutation score must be at least 80%
- Mutation report: [reports/mutation/mutation.html](reports/mutation/mutation.html)

### Format code

```bash
npm run pretty
```

Formats `src/`, `e2e/` and `playwright.config.ts`.

### Audit for vulnerabilities

```bash
npm run audit
```

### Lint code

```bash
npm run lint
```

Lints `src/`, `e2e/` and `playwright.config.ts`.

### Type check

```bash
npm run typecheck
```

### Scan for suspicious code

```bash
npm run scan
```

Runs `scan-suspicious.js` (`npm run suspicious` is an alias). It also fails if any `.js`/`.jsx` file exists under `src/` or `e2e/`.

### Detect duplicated code

```bash
npm run duplication
```

### Analyze the bundle

```bash
npm run analyze
```

Builds the app and writes the report to `reports/visualizer/stats.html`.

## Versioning

Update the UI package version and create a git tag:

```bash
npm version <version number>
```

---

For questions or contributions, please open an issue or pull request in the [main project repository](https://github.com/VREMSoftwareDevelopment/bwmon).

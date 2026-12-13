# Bandwidth Monitor React UI

React user interface for the **bwmon** project. For server-side setup, see the main [README.md](../README.md). For coding rules and test thresholds, see [AGENTS.md](../AGENTS.md).

## Tech Stack

- React, TypeScript
- [Vite](https://vite.dev/) with [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react/README.md) and [Emotion](https://emotion.sh/) (the Emotion Babel plugin is applied for production builds only)
- [Material UI](https://mui.com/) and [ApexCharts](https://apexcharts.com/)
- React Router, [Luxon](https://moment.github.io/luxon/) for dates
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

## Usage

| Command | Purpose |
| --- | --- |
| `npm install` | Install dependencies |
| `npm start` | Start the Vite development server at [http://localhost:3000](http://localhost:3000) |
| `npm run build` | Build the production bundle into the `build` folder |
| `npm run serve` | Preview the production build with Vite |

## Testing & Quality

| Command | Purpose |
| --- | --- |
| `npm test` | Run unit tests interactively |
| `npm run test:once` | Run unit tests once |
| `npm run test:coverage` | Run unit tests with coverage. Report: [reports/coverage/lcov-report/index.html](reports/coverage/lcov-report/index.html) |
| `npm run test:CI` | Run the same coverage run without file parallelism (used in CI) |
| `npm run test:e2e` | Run Playwright E2E tests. Starts the dev server automatically. Report: [reports/playwright/html/index.html](reports/playwright/html/index.html) |
| `npm run test:mutation` | Run mutation tests. Report: [reports/mutation/mutation.html](reports/mutation/mutation.html) |
| `npm run pretty` | Format `src/`, `e2e/` and `playwright.config.ts` |
| `npm run lint` | Lint `src/`, `e2e/` and `playwright.config.ts` |
| `npm run typecheck` | Type check |
| `npm run audit` | Audit for vulnerabilities |
| `npm run scan` | Run `scan-suspicious.js` (`npm run suspicious` is an alias). Also fails if any `.js`/`.jsx` file exists under `src/` or `e2e/` |
| `npm run duplication` | Detect duplicated code |
| `npm run analyze` | Build the app and write the bundle report to `reports/visualizer/stats.html` |

Before the first E2E run, install the browsers: `npx playwright install`.

## Versioning

Update the UI package version and create a git tag:

```bash
npm version <version number>
```

# AGENTS.md - AI Coding Agent Instructions

- See [README.md](README.md) for project overview, installation, and commands.
- See [react/README.md](react/README.md) for frontend development commands.
- See [server/README.md](server/README.md) for server scripts documentation.

## Critical Requirements

### Testing

- **100% code coverage is mandatory**
- Mutation test threshold: 80%
- Co-locate unit tests with source files (`*.test.ts`, `*.test.tsx`)
- Use `MemoryRouter` (not `BrowserRouter`) for component testing
- Use Testing Library (`@testing-library/react`, `fireEvent`)
- E2E tests select elements by `#id`

### Code Style

- **4-space indentation**
- **Single quotes** for strings
- **Max complexity: 5** per function (ESLint warning)
- **TypeScript only** under `src/` and `e2e/`
- **TypeScript strict mode** is required
- Do not use:
    - `any`
    - `@ts-ignore`
    - non-null assertions (`!`) in production code
- Use TypeScript interfaces for component props
- Run `npm run pretty`, `npm run lint` and `npm run typecheck` before committing (lint uses `--max-warnings 0`, so warnings fail)
- All source files include the Apache 2.0 license header except approved entry points and barrel files

### Import Aliases

Use path aliases for imports across folders: `@components`, `@hooks`, `@features`, `@services`, `@utils`, `@test-utils`. Use relative imports inside a folder.

## Architectural Constraints

### Frontend

- Functional React components only
- Use `HashRouter`
- Do not introduce Redux
- Do not introduce React Context for application state
- Use custom hooks for data-fetching logic
- Use explicit return types on custom hooks
- Continue using simple props-drilling patterns

### Data & Services

- Use the existing class-based singleton service pattern
- Continue using Fetch API with async/await
- Respect the existing cache behaviour in `API.Store`
- IP addresses are stored as `bigint` in `Data.IP`: an IPv4 address as its 32-bit value, an IPv6 address as its 128-bit value
- Use `toIP()` and `fromIP()` for conversion

### Error Handling

- Use `react-error-boundary`
- Display unexpected errors through `ErrorDisplay`
- Narrow caught exceptions using `instanceof Error`

## Backend (server/)

### Shell Scripts

- POSIX shell only (see [Development Constraints](server/README.md#development-constraints))
- Limit dependencies to tools available on AsusWRT-Merlin
- Preserve compatibility with existing installations
- New or changed code requires tests in `server/test/test_ipv4.sh` (IPv4), `server/test/test_ipv6.sh` (IPv6) or `server/test/test_common.sh` (both), with shared functions in `server/test/helpers.sh`; run them with `sh server/test/run.sh` (needs Docker)
- **100% line coverage of `server/bwmon.sh` is mandatory**; `run.sh` reports it and lists the lines without a scenario
- `server/test/check.sh` is a router check tool without tests; it is read-only and must not change rules, counters or files on the router

### Data Format

Usage records in `usage.db` are written by `server/bwmon.sh` and parsed by `react/src/services/Usage.ts` into `Data`. See [Data Format](server/README.md#data-format) for the record format.

`year`, `month`, `total`, `days` and `average` are derived by the UI, not stored.

Rules:

- Preserve backward compatibility where possible
- Changes to this format require corresponding UI updates

### Logging

- Information, warnings and errors all go to stdout; no script redirects messages to stderr
- `log()` in `server/bwmon.sh` writes to stdout and to `/opt/var/log/bwmon.log`

## Project-Specific Conventions

- Use `CellInfo<T>` for table column metadata
- Selection memory is implemented in `hooks/Memory.ts`
- Tests that depend on memory state should call `clearMemories()`

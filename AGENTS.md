# AGENTS.md - AI Coding Agent Instructions

> Universal instructions for AI coding agents (Copilot, Claude, Cursor, Codex, etc.)

- See [README.md](README.md) for project overview, installation, and commands.
- See [react/README.md](react/README.md) for frontend development commands.
- See [server/README.md](server/README.md) for server scripts documentation.

## Critical Requirements

### Testing

- **100% code coverage is mandatory**
- Mutation test threshold: 80%
- Co-locate unit tests with source files (`*.test.ts`, `*.test.tsx`)
- Use `MemoryRouter` (not `BrowserRouter`) for component testing
- Use Testing Library (`@testing-library/react`, `user-event`)
- E2E tests use `data-testid` attributes for element selection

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
- Run `npm run pretty` before committing
- All source files include the Apache 2.0 license header except approved entry points and barrel files

### Import Aliases

Always use path aliases instead of relative imports.

```typescript
import Component from '@components/Component';
import { useHook } from '@hooks/UseHook';
import { service } from '@services/Service';
import { util } from '@utils/Util';
```

Available aliases:

- `@components`
- `@hooks`
- `@features`
- `@services`
- `@utils`
- `@test-utils`

## Architectural Constraints

### Frontend

- Functional React components only
- Do not introduce class components
- Use React hooks for state and lifecycle management
- Do not introduce Redux
- Do not introduce React Context for application state
- Use custom hooks for data-fetching logic
- Use explicit return types on custom hooks
- Continue using simple props-drilling patterns

### Routing

- Use `HashRouter`
- Use `MemoryRouter` in tests

### Data & Services

- Use the existing class-based singleton service pattern
- Continue using Fetch API with async/await
- Respect the existing cache behaviour in `API.Store`
- IP addresses are stored as 32-bit integers
- Use `toIPv4()` and `fromIPv4()` for conversion

### Error Handling

- Use `react-error-boundary`
- Display unexpected errors through `ErrorDisplay`
- Narrow caught exceptions using `instanceof Error`

## Backend (server/)

### Shell Scripts

- Target environment: AsusWRT-Merlin routers
- Prefer POSIX shell syntax where practical
- Limit dependencies to tools available on AsusWRT-Merlin
- Preserve compatibility with existing installations
- Validate input before processing
- Prefer reusable functions over duplicated code

### Data Format

Usage records in `usage.db` (written by `server/bwmon.sh`, parsed by `react/src/services/Usage.ts` into `Data`) use the following format:

```text
YYYY-MM,IP,MAC,USER,USAGE_IN,USAGE_OUT,CREATE_TIME,UPDATE_TIME
```

`year`, `month`, `total`, `days` and `average` are derived by the UI, not stored.

Rules:

- Preserve backward compatibility where possible
- Changes to this format require corresponding UI updates

### Logging

- User-facing information goes to stdout
- Errors go to stderr

## Project-Specific Conventions

### Tables

- Use `CellInfo<T>` for table column metadata

### In-Memory State

- Selection memory is implemented in `hooks/Memory.ts`
- Tests that depend on memory state should call `clearMemories()`

## Build Constraints

- Base path is `/bwmon/`
- Run `npm run typecheck`

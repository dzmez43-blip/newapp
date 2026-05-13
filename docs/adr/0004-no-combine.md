# ADR 0004 — No Combine

**Date:** 2026-05-13
**Status:** Accepted

## Context

Two reactive paradigms in one codebase is one too many. iOS 17 gives us
`@Observable` + structured concurrency, which covers everything we used
Combine for.

## Decision

No `import Combine` anywhere in the app. UI uses `@Observable`. Async work
uses `async/await` and `AsyncStream`/`AsyncSequence`.

## Consequences

- Smaller mental model, less boilerplate.
- Some Apple SDKs (e.g., older Firebase APIs) expose Combine — we wrap them
  in async functions at the `AppServicesLive` boundary.

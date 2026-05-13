# ADR 0001 — SwiftData over Core Data

**Date:** 2026-05-13
**Status:** Accepted

## Context

We need on-device persistence for items, tags, and embeddings. iOS 17 is the
minimum we can justify (covers ~90 % of paying users in our target demo).

## Decision

Use SwiftData. Wrap it behind `Persistence` repository protocols so we are
not coupled to it long-term.

## Consequences

- Faster modeling, fewer ceremony files than Core Data.
- We pay for SwiftData's still-young migration story; mitigated by versioning
  the schema explicitly and exporting JSON snapshots in tests.
- `@Model` types are kept inside `Persistence` only. The domain layer
  (`AppCore`) uses plain `Sendable` structs; we map at the repository boundary.

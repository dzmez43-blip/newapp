# ScrollVault — Architecture

## 1. Module map (iOS)

```
App                     ← entry point, composition root, DI
├── DesignSystem        ← tokens, components, haptics
├── AppCore             ← domain models, errors, pure logic. NO Apple frameworks.
├── AppServices         ← service protocols + in-memory fakes
├── AppServicesLive     ← Firebase / RevenueCat / OpenAI implementations
├── Persistence         ← SwiftData stack, migrations, repositories
├── SearchKit           ← embedding + ranking + index
└── Features
    ├── OnboardingFeature
    ├── CaptureFeature
    ├── VaultFeature
    ├── SearchFeature
    ├── PaywallFeature
    └── SettingsFeature
```

**Rule:** features depend on `AppCore` + `AppServices` + `DesignSystem` only.
They never import `AppServicesLive`, Firebase, or RevenueCat directly. The
`App` target is the only place where live services are constructed and
injected.

This is a hexagonal / ports-and-adapters layout. Tests and Previews use the
in-memory fakes from `AppServices`. Production wires `AppServicesLive`.

## 2. Data flow

```
User intent
   │
   ▼
View (SwiftUI)  ──observes──▶  ViewModel (@Observable)
                                   │
                                   ▼
                              Service protocol
                                   │
              ┌────────────────────┼────────────────────┐
              ▼                    ▼                    ▼
        Live (Firebase)      Fake (in-memory)     Test mock
```

Concurrency model: structured concurrency end-to-end. All service methods are
`async throws`. No Combine. No callbacks. UI state is `@MainActor`-isolated
`@Observable` view models.

## 3. Storage

| Layer | Tech | Role |
| --- | --- | --- |
| Local source of truth | SwiftData (iOS 17+) | All items, tags, vectors-in-blob |
| Cloud mirror | Firestore | Per-user `/users/{uid}/items/{id}` + metadata |
| Blob storage | Firebase Storage | Images, audio, thumbnails |
| Vector index (local) | HNSW in-memory, persisted as `Data` blob | Built from SwiftData |
| Vector index (cloud) | Firestore `embeddings` subcollection | Used for cross-device sync |

Sync algorithm: each item carries `(updatedAt, deviceId, vectorClock)`.
Conflict policy is **last-writer-wins per field**, except `tags` which merges
as a set union. Soft deletes via `deletedAt`; tombstones GC'd after 30 days.

## 4. Search pipeline

```
query  →  normalize  →  embed (on-device or cloud)  →  cosine k-NN (top 50)
                                                              │
       ┌──────────────────────────────────────────────────────┘
       ▼
   BM25 over title + extracted text (top 50)
       │
       ▼
   merge + reciprocal-rank-fusion  →  feature re-rank (recency, type)  →  top 20
```

Embedding model selection:
- **On-device:** `NLContextualEmbedding` (iOS 17+, 512-dim, multilingual)
- **Cloud:** `text-embedding-3-small` (1536-dim, better recall on long text)
- We store both when cloud is available; query path picks the matching index.

## 5. Backend

Firebase Functions (TypeScript, Node 20). One function per concern:

| Function | Trigger | Purpose |
| --- | --- | --- |
| `onItemCreate` | Firestore onCreate | Kick off extraction + embedding |
| `extractContent` | callable | URL unfurl, OCR, ASR |
| `embedText` | callable | OpenAI embeddings, cached by content hash |
| `revenueCatWebhook` | https | Update subscription state on Firestore |
| `stripeWebhook` | https | Admin-only refunds and comps |
| `deleteAccount` | callable | GDPR delete: Firestore + Storage + Auth |
| `dailyDigest` | pub/sub schedule | Optional re-engagement notification |

All callables enforce App Check. Webhooks verify HMAC signatures.

## 6. Security

- Sign in with Apple (primary), anonymous (onboarding), email-link (fallback).
- App Check (DeviceCheck on iOS) on every callable and Firestore rule.
- Firestore rules enforce `request.auth.uid == resource.data.ownerId`.
- Storage rules: per-user prefixes only.
- All client → backend traffic is HTTPS; certificate pinning for OpenAI calls
  proxied through our Functions (we never ship the OpenAI key in the iOS app).
- Crash and analytics PII scrubbing: titles and queries are *not* sent to
  Crashlytics; only stable IDs and counts.

## 7. Observability

- Firebase Crashlytics for crashes
- Firebase Analytics for funnel events (capture, search, paywall view, purchase)
- Cloud Logging for backend; structured JSON, severity-tagged
- A single `AnalyticsEvent` enum in `AppCore` is the contract; no string events
  scattered across the codebase

## 8. CI

| Pipeline | Trigger | Steps |
| --- | --- | --- |
| `ios-build.yml` | PR | Resolve SPM, build all targets, run unit tests |
| `backend.yml` | PR touching `backend/` | `npm ci`, `tsc --noEmit`, `npm test`, lint |
| `swift-pure.yml` | PR touching `ios/Packages/AppCore` | `swift test` on Linux for fast feedback |

## 9. ADRs

See `docs/adr/` — short, dated decision records. Notable:

- `0001-swiftdata-over-coredata.md`
- `0002-revenuecat-as-storekit-facade.md`
- `0003-firestore-not-pgvector-for-v1.md`
- `0004-no-combine.md`

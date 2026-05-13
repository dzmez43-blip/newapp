# ScrollVault — Engineering Roadmap

Each milestone ends with **green CI and a demoable build.**

## M0 — Foundation (this PR)

- Repo scaffold, SPM workspace, modules wired
- Domain models + service protocols + fakes
- Live service skeletons (compile, but stubbed)
- Backend skeleton (TypeScript, builds clean)
- Firestore + Storage rules baseline
- CI green for: SPM resolve, `swift test` on AppCore, `tsc --noEmit` on backend

**Exit:** any senior iOS engineer can clone and run `swift build` and `npm run build`.

## M1 — Capture & Vault (week 1–2)

- Share-extension target
- In-app capture (paste / image picker / voice)
- SwiftData persistence + migrations v1
- Vault list with filters and detail view
- DesignSystem v1 (tokens, list cells, chips, empty states)

**Exit:** offline capture and browse work end-to-end on device.

## M2 — Extraction & Search (week 3–4)

- Vision OCR for images
- URL unfurl via Functions (oEmbed → meta → readability fallback)
- Whisper ASR via Functions
- On-device embeddings (`NLContextualEmbedding`)
- Hybrid BM25 + cosine search with RRF
- SearchFeature UI

**Exit:** semantic search works offline on captured items.

## M3 — Sync, Auth, Monetization (week 5–6)

- Sign in with Apple, anonymous → linked migration
- Firestore sync with conflict resolution
- RevenueCat integration, paywall UI, entitlement gating
- Settings: account, sub status, export, delete

**Exit:** multi-device sync, paywall enforcement, account delete tested.

## M4 — Onboarding & Polish (week 7)

- 3-screen onboarding with permission priming
- First-capture coachmark
- Empty states, error states, retry UX
- Haptics, animation pass
- App Store assets, privacy nutrition labels

**Exit:** TestFlight build to 50 internal users.

## M5 — Launch readiness (week 8)

- Crashlytics + Analytics dashboards
- Performance pass (cold start < 1.2 s, search p50 < 200 ms)
- Accessibility audit (Dynamic Type, VoiceOver)
- Localization hooks (en first, strings extracted)
- App Store submission

**Exit:** App Store approval, Day-0 launch.

## Post-launch (v1.1+)

- "Ask your vault" RAG chat
- Siri Shortcuts
- Apple Watch quick-capture
- Browser extension (Safari Web Extension)

# ScrollVault

A personal vault for the things you scroll past. Save tweets, TikToks, Reels,
links, screenshots, and voice memos. ScrollVault extracts the text (OCR +
transcription + link unfurling), embeds it, and lets you find anything by
**meaning**, not keyword. Ask "that miso recipe" — it finds it.

## Status

Foundation phase. The repo is wired for a senior iOS team to pick up and ship.

- `docs/` — product spec, architecture, roadmap, decisions
- `ios/` — modular SwiftUI app (Swift Package Manager workspace)
- `backend/` — Firebase Functions (TypeScript, Node 20)
- `firebase/` — Firestore + Storage rules, indexes, emulator config
- `.github/workflows/` — CI for iOS, backend, and Swift package tests

See [`docs/SPEC.md`](docs/SPEC.md) for the product, [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
for the system, and [`docs/ROADMAP.md`](docs/ROADMAP.md) for what ships when.

## Quick start

```bash
# iOS (requires macOS + Xcode 16)
cd ios && open ScrollVault.xcodeproj
# or for the SPM workspace:
swift build --package-path ios

# Backend
cd backend && npm install && npm run build

# Firebase emulators
firebase emulators:start
```

## Required secrets

| Key | Where | Purpose |
| --- | --- | --- |
| `OPENAI_API_KEY` | Functions config | Embeddings + transcription |
| `REVENUECAT_PUBLIC_API_KEY` | iOS `Secrets.xcconfig` | Subscriptions |
| `REVENUECAT_WEBHOOK_SECRET` | Functions config | Subscription webhooks |
| `STRIPE_SECRET_KEY` | Functions config | Web admin billing only |
| `GoogleService-Info.plist` | `ios/App/Resources/` | Firebase iOS SDK |

None of these are committed. See [`docs/SECRETS.md`](docs/SECRETS.md).

## License

Proprietary. All rights reserved.

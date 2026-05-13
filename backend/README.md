# ScrollVault — Backend

Firebase Functions (TypeScript, Node 20). One function per concern.

## Functions

| Name | Trigger | Purpose |
| --- | --- | --- |
| `embedText` | callable | OpenAI embeddings, with content-hash cache and per-user daily quota |
| `extractUnfurl` | callable | URL → title/description/thumbnail/snippet |
| `extractOCR` | callable | Image → text (OpenAI vision) |
| `extractTranscribe` | callable | Audio → text (Whisper) |
| `revenueCatWebhook` | https | Mirrors RC entitlements into `users/{uid}` |
| `stripeWebhook` | https | Admin-only refunds/cancellations |
| `deleteAccount` | callable | GDPR wipe (Storage + Firestore + Auth) |
| `onItemCreate` | Firestore trigger | Server-side enrichment of new items |

## Local development

```bash
cd backend
cp .env.example .env  # fill in OPENAI_API_KEY etc
npm install
npm run build         # tsc
npm run serve         # firebase emulators:start
```

## Deploy

```bash
firebase functions:secrets:set OPENAI_API_KEY
firebase functions:secrets:set REVENUECAT_WEBHOOK_SECRET
firebase functions:secrets:set STRIPE_WEBHOOK_SECRET
npm run deploy
```

## Testing

`npm test` runs vitest. Unit tests for pure helpers live next to the source
under `*.test.ts`. Integration tests against the emulator are out of scope
for M0 — they ship in M1 once the Persistence layer is wired in.

## Style

- Each function definition uses v2 `onCall`/`onRequest`/`onDocumentCreated`.
- Inputs validated with `zod`.
- Errors thrown as `HttpsError` with stable codes the iOS LiveErrorMapper
  knows how to translate.
- `enforceAppCheck: true` on every callable.

# Secrets

Nothing in this list is committed. CI receives them as encrypted secrets;
local dev reads from gitignored files.

## iOS

Create `ios/App/Resources/Secrets.xcconfig` from `Secrets.xcconfig.example`:

```
REVENUECAT_PUBLIC_API_KEY = appl_xxx
APP_API_BASE_URL = https://us-central1-scrollvault-prod.cloudfunctions.net
```

Drop the Firebase iOS plist at:

```
ios/App/Resources/GoogleService-Info.plist
```

## Backend

```bash
firebase functions:config:set \
  openai.key="sk-..." \
  revenuecat.webhook_secret="..." \
  stripe.secret="sk_live_..."
```

Or for local emulator runs, copy `backend/.env.example` → `backend/.env`.

## Rotating secrets

1. Update in the secret manager (1Password / Doppler / GitHub Actions secrets).
2. `firebase functions:config:set ...` then `firebase deploy --only functions`.
3. Invalidate the old value at the provider.
4. Verify with the smoke test in `backend/scripts/smoke.ts`.

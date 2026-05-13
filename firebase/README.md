# Firebase configuration

| File | Role |
| --- | --- |
| `firestore.rules`        | Default-deny, owner+AppCheck per document |
| `firestore.indexes.json` | Composite indexes for the queries the app actually runs |
| `storage.rules`          | Per-user prefix, content-type and size limits |
| `../firebase.json`       | Pointers + emulator ports |
| `../.firebaserc`         | Project aliases (default / staging / production) |

## Test the rules

```bash
firebase emulators:exec --only firestore,storage \
  "npx -y @firebase/rules-unit-testing@latest run firebase/test"
```

(Tests live in `firebase/test/` and ship in M1 alongside the Persistence
package.)

## Deploy

```bash
firebase use staging
firebase deploy --only firestore:rules,firestore:indexes,storage:rules
```

## Critical rule invariants

1. **Default-deny.** No path is reachable without an explicit `allow`.
2. **App Check enforced.** Every `allow` requires `request.app_check != null`.
3. **Owner only.** All user data is keyed by `users/{uid}` and gated on
   `request.auth.uid == uid`.
4. **No client writes to subscription fields.** The webhook
   (`revenueCatWebhook`) is the only writer.
5. **No deletes from clients.** `users/{uid}` deletes route through the
   `deleteAccount` Cloud Function so we can scrub Storage + Auth in the
   same transaction.

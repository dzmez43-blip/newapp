# ScrollVault — Product Specification

> **Owner:** Founding engineering
> **Status:** Locked for v1.0
> **Last revised:** 2026-05-13

## 1. One-line product

ScrollVault is a private, offline-first vault for the social, web, and personal
content you want to remember — searchable by meaning, not keyword.

## 2. Why now

Users save 30+ TikToks, Reels, tweets, and links per week. Native bookmarks
are graveyards: linear, unsearchable, vendor-locked. Apple's NaturalLanguage
embeddings and cheap server-side embedding APIs make semantic recall practical
on-device. No competitor does cross-platform semantic recall well.

## 3. Target user (v1)

- 22–40, mobile-first, "saves everything, finds nothing"
- Creators and researchers who want a *second brain* without the Notion overhead
- Willing to pay $4.99/mo or $39.99/yr if recall is genuinely magical

## 4. Core loop

```
Capture  →  Extract  →  Embed  →  Recall
  share        OCR /        on-device      natural-language
  sheet        ASR          + cloud        search + filters
  paste        unfurl       index
  voice
```

Success metric: **time-to-find** for an item the user added > 7 days ago.
Target: < 5 seconds, including typing the query.

## 5. Feature scope (v1.0)

### Must ship

| ID | Feature | Notes |
| --- | --- | --- |
| F1 | Share-sheet capture | URLs, images, text, video links |
| F2 | In-app paste / camera / voice capture | |
| F3 | Auto-extraction | URL unfurl, image OCR (Vision), audio ASR (Whisper API) |
| F4 | On-device embedding index | NaturalLanguage `NLContextualEmbedding` (iOS 17+) |
| F5 | Cloud embedding fallback | OpenAI `text-embedding-3-small` for richer recall |
| F6 | Semantic search | Hybrid: BM25 + cosine, re-ranked |
| F7 | Vault list + filters | Type, tag, date, source |
| F8 | Tags + collections | Auto-tagged via embeddings |
| F9 | Cloud sync | Firestore + Storage, last-write-wins with vector clock |
| F10 | Auth | Sign in with Apple, anonymous-to-linked migration |
| F11 | Paywall | RevenueCat, monthly + annual + lifetime |
| F12 | Onboarding | 3 screens + permission priming + first-capture demo |
| F13 | Settings | Account, subscription, export, delete-all, privacy |
| F14 | Offline mode | Full read + capture; sync resumes on connectivity |

### Cut from v1.0 (parking lot)

- Shared vaults / collaboration
- Web app (read-only)
- Browser extension
- Android
- AI summaries / "ask your vault" chat (v1.1)
- Apple Watch capture
- Siri Shortcuts (v1.1 — easy add)

## 6. Non-goals

- We are not a notes app. No rich-text editor.
- We are not a cloud drive. No arbitrary file storage.
- We are not a social product. No sharing, no feed.

## 7. Privacy & data posture

- All content encrypted at rest in Firestore/Storage (Google-managed keys v1;
  customer-managed v2).
- Embeddings computed on-device when possible; cloud embedding only with user
  consent toggle (default ON for free tier, OFF available for Pro).
- "Delete my data" is a single button and wipes Firestore + Storage + Auth in
  ≤ 30 seconds, confirmed by Functions audit log.
- No third-party trackers. Analytics via Firebase only, with opt-out.

## 8. Monetization

| Tier | Price | Limits |
| --- | --- | --- |
| Free | $0 | 50 items, on-device search only, no sync |
| Pro Monthly | $4.99 | Unlimited, cloud sync, cloud embeddings, voice capture |
| Pro Annual | $39.99 | Same as monthly, 33% saving |
| Pro Lifetime | $99.99 | One-time, all current + future features |

Stripe is used **only** in the web admin (refunds, comps). All consumer
purchases route through StoreKit 2 via RevenueCat.

## 9. Success metrics

- D1 retention ≥ 45 %
- D30 retention ≥ 20 %
- Free → Pro conversion ≥ 4 % within 7 days
- Median items-per-user-per-week ≥ 5
- Search satisfaction (thumbs-up on result) ≥ 70 %

## 10. Risks & mitigations

| Risk | Mitigation |
| --- | --- |
| OpenAI API outage | On-device embeddings fall back automatically |
| App Store rejection (3.1.1 — external purchase) | Stripe gated behind admin-only web; iOS uses StoreKit only |
| TikTok / Instagram unfurl breakage | oEmbed first, headless fetch fallback, graceful degradation |
| Embedding cost spikes | Per-user cap on cloud embeddings; batch + cache |
| Vector store scaling | Start in Firestore (per-user collection); migrate to pgvector when > 100k vectors/user |

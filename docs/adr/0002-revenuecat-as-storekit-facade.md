# ADR 0002 — RevenueCat as the StoreKit facade

**Date:** 2026-05-13
**Status:** Accepted

## Context

We need iOS subscriptions, server-side validation, and a path to Android +
web later. Building this directly on StoreKit 2 is doable but expensive in
edge cases (refunds, family sharing, restore, grace periods).

## Decision

Use RevenueCat as the SDK and entitlement source of truth. Stripe is used
only in the web admin for comps and refund handling for non-iOS purchases.

## Consequences

- One vendor we depend on for billing truth. Acceptable risk; RevenueCat
  exposes raw receipts and we keep webhooks mirrored to Firestore so we can
  exit if needed.
- We define entitlements (`pro`) in RevenueCat dashboard, not in code.
- iOS app *never* calls Stripe. App Store rule 3.1.1 compliant.

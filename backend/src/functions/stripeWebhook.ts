import { onRequest } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { createHmac, timingSafeEqual } from "node:crypto";
import { log } from "../lib/log";

/**
 * Admin-only Stripe webhook for the web admin (refunds, comps, manual
 * grants). The consumer iOS app NEVER touches Stripe — App Store rules
 * require all consumable subscriptions go through StoreKit.
 *
 * We verify the Stripe-Signature header without pulling in the official
 * Stripe SDK (it's heavy) — Stripe documents the verification algorithm,
 * which is HMAC-SHA256 of "<timestamp>.<rawBody>" with the endpoint secret.
 */
export const stripeWebhook = onRequest(
  {
    region: "us-central1",
    memory: "256MiB",
    timeoutSeconds: 20,
    invoker: "public",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }
    if (!verifyStripeSignature(req)) {
      log.warn("rejected Stripe webhook: bad signature");
      res.status(400).send("invalid signature");
      return;
    }

    const event = req.body as Record<string, unknown>;
    const type = String(event.type ?? "");
    log.info("stripe webhook", { type });

    if (type === "charge.refunded" || type === "customer.subscription.deleted") {
      const dataObject = ((event.data as Record<string, unknown> | undefined)?.object ?? {}) as Record<string, unknown>;
      const metadata = (dataObject.metadata ?? {}) as Record<string, string>;
      const uid = metadata.uid;
      if (uid) {
        const db = getFirestore();
        await db.collection("users").doc(uid).set(
          {
            subscriptionTier: "free",
            subscription: {
              tier: "free",
              willRenew: false,
              updatedAt: FieldValue.serverTimestamp(),
              lastEventType: type,
            },
          },
          { merge: true }
        );
      }
    }
    res.status(200).send("ok");
  }
);

function verifyStripeSignature(req: {
  headers: Record<string, string | string[] | undefined>;
  rawBody?: Buffer;
}): boolean {
  const secret = process.env.STRIPE_WEBHOOK_SECRET ?? "";
  if (!secret) {
    log.error("STRIPE_WEBHOOK_SECRET not configured");
    return false;
  }
  const header = headerString(req.headers["stripe-signature"]);
  const raw = req.rawBody;
  if (!header || !raw) return false;

  // Header format: t=<timestamp>,v1=<sig>,v1=<sig>...
  const parts = Object.fromEntries(
    header.split(",").map((kv) => {
      const [k, v] = kv.split("=");
      return [k.trim(), v?.trim() ?? ""];
    })
  );
  const ts = parts["t"];
  const v1 = parts["v1"];
  if (!ts || !v1) return false;

  const signedPayload = `${ts}.${raw.toString("utf8")}`;
  const expected = createHmac("sha256", secret).update(signedPayload).digest("hex");
  const a = Buffer.from(expected);
  const b = Buffer.from(v1);
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

function headerString(v: string | string[] | undefined): string | undefined {
  return Array.isArray(v) ? v[0] : v;
}

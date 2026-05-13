import { onRequest } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { createHmac, timingSafeEqual } from "node:crypto";
import { log } from "../lib/log";

/**
 * RevenueCat webhook: mirrors entitlement changes into Firestore so the
 * iOS app's offline reads of subscription state are accurate.
 *
 * Body documented at: https://www.revenuecat.com/docs/webhooks
 *
 * Auth is via Authorization header carrying the configured shared secret;
 * we additionally verify an HMAC if RevenueCat sends one (newer projects).
 */
export const revenueCatWebhook = onRequest(
  {
    region: "us-central1",
    memory: "256MiB",
    timeoutSeconds: 20,
    invoker: "public", // public endpoint, but secret-validated
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }
    if (!verifyAuth(req)) {
      log.warn("rejected RC webhook: bad auth");
      res.status(401).send("unauthorized");
      return;
    }

    const event = (req.body?.event ?? {}) as Record<string, unknown>;
    const appUserId = String(event["app_user_id"] ?? "");
    if (!appUserId) {
      res.status(400).send("missing app_user_id");
      return;
    }

    const type = String(event["type"] ?? "");
    const productId = String(event["product_id"] ?? "");
    const expirationMs = Number(event["expiration_at_ms"] ?? 0);
    const isTrial = Boolean(event["is_trial_period"] ?? false);
    const willRenew = type !== "CANCELLATION" && type !== "EXPIRATION";
    const tier = inferTier(productId);

    const db = getFirestore();
    await db.collection("users").doc(appUserId).set(
      {
        subscriptionTier: tier,
        subscription: {
          tier,
          productId,
          expiresAt: expirationMs ? new Date(expirationMs) : null,
          isTrial,
          willRenew,
          updatedAt: FieldValue.serverTimestamp(),
          lastEventType: type,
        },
      },
      { merge: true }
    );
    log.info("rc webhook applied", { appUserId, tier, type });
    res.status(200).send("ok");
  }
);

function verifyAuth(req: { headers: Record<string, string | string[] | undefined>; rawBody?: Buffer }): boolean {
  const expected = process.env.REVENUECAT_WEBHOOK_SECRET ?? "";
  if (!expected) {
    log.error("REVENUECAT_WEBHOOK_SECRET not configured");
    return false;
  }

  const authHeader = stringHeader(req.headers["authorization"]);
  if (authHeader && safeEquals(authHeader, `Bearer ${expected}`)) return true;

  // HMAC-SHA256 fallback. RC sends a hex digest in `X-RevenueCat-Signature`.
  const sig = stringHeader(req.headers["x-revenuecat-signature"]);
  const raw = req.rawBody;
  if (sig && raw) {
    const computed = createHmac("sha256", expected).update(raw).digest("hex");
    return safeEquals(sig, computed);
  }
  return false;
}

function inferTier(productId: string): "free" | "proMonthly" | "proAnnual" | "proLifetime" {
  const p = productId.toLowerCase();
  if (p.includes("lifetime")) return "proLifetime";
  if (p.includes("annual") || p.includes("year")) return "proAnnual";
  if (p.includes("month")) return "proMonthly";
  return "free";
}

function stringHeader(v: string | string[] | undefined): string | undefined {
  if (Array.isArray(v)) return v[0];
  return v;
}

function safeEquals(a: string, b: string): boolean {
  const ab = Buffer.from(a);
  const bb = Buffer.from(b);
  if (ab.length !== bb.length) return false;
  return timingSafeEqual(ab, bb);
}

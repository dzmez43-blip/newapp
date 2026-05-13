import { getFirestore, FieldValue } from "firebase-admin/firestore";

/**
 * Per-day per-user cap on cloud-embedding calls. Free users get a small
 * allowance so spam doesn't burn our OpenAI bill; Pro users get a large one
 * (still capped to detect abuse).
 */

const DAILY_FREE_LIMIT = 100;
const DAILY_PRO_LIMIT = 5_000;

export interface QuotaResult {
  allowed: boolean;
  remaining: number;
  resetAt: number; // epoch ms
}

export async function checkAndIncrementCloudEmbedQuota(uid: string, count: number): Promise<QuotaResult> {
  const db = getFirestore();
  const dayKey = new Date().toISOString().slice(0, 10); // YYYY-MM-DD UTC
  const ref = db.collection("users").doc(uid).collection("quotas").doc(dayKey);

  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const tier = (await tx.get(db.collection("users").doc(uid))).data()?.subscriptionTier ?? "free";
    const limit = tier === "free" ? DAILY_FREE_LIMIT : DAILY_PRO_LIMIT;
    const used = (snap.data()?.embedCount as number | undefined) ?? 0;

    if (used + count > limit) {
      return {
        allowed: false,
        remaining: Math.max(0, limit - used),
        resetAt: nextUTCMidnight(),
      };
    }
    tx.set(ref, { embedCount: FieldValue.increment(count), updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    return {
      allowed: true,
      remaining: limit - used - count,
      resetAt: nextUTCMidnight(),
    };
  });
}

function nextUTCMidnight(): number {
  const now = new Date();
  const next = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1));
  return next.getTime();
}

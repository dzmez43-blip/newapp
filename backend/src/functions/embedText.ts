import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { createHash } from "node:crypto";
import { getFirestore } from "firebase-admin/firestore";
import { requireAuth } from "../lib/auth";
import { getOpenAI } from "../lib/openai";
import { checkAndIncrementCloudEmbedQuota } from "../lib/quotas";
import { log } from "../lib/log";

const InputSchema = z.object({
  texts: z.array(z.string().min(1).max(8000)).min(1).max(64),
  model: z.enum(["text-embedding-3-small", "text-embedding-3-large"]).default("text-embedding-3-small"),
});

interface EmbedResponse {
  vectors: number[][];
  dimension: number;
  model: string;
  cacheHits: number;
}

/**
 * Embed one or more strings via OpenAI. Caches each (model, sha256(text))
 * vector in `embeddings_cache/{hash}` so identical content across users
 * burns the API quota only once.
 *
 * Caller must be authenticated. Daily per-user quota enforced.
 */
export const embedText = onCall(
  {
    region: "us-central1",
    memory: "512MiB",
    cpu: 1,
    timeoutSeconds: 30,
    enforceAppCheck: true,
  },
  async (req) => {
    const { uid, data } = requireAuth(req);
    const parsed = InputSchema.safeParse(data);
    if (!parsed.success) {
      throw new HttpsError("invalid-argument", parsed.error.message);
    }
    const { texts, model } = parsed.data;

    const quota = await checkAndIncrementCloudEmbedQuota(uid, texts.length);
    if (!quota.allowed) {
      throw new HttpsError("resource-exhausted", "Cloud embedding quota reached.", {
        remaining: quota.remaining,
        resetAt: quota.resetAt,
      });
    }

    const db = getFirestore();
    const cacheCol = db.collection("embeddings_cache");
    const hashes = texts.map((t) => sha256(`${model}:${t}`));

    // Step 1: read cache for all hashes in one batch.
    const cached = await Promise.all(hashes.map((h) => cacheCol.doc(h).get()));
    const vectors: (number[] | null)[] = cached.map((doc) => {
      const v = doc.data()?.vector as number[] | undefined;
      return v ?? null;
    });

    // Step 2: call OpenAI for the misses.
    const missIndexes = vectors.map((v, i) => (v === null ? i : -1)).filter((i) => i !== -1);
    let dimension = 0;
    if (missIndexes.length > 0) {
      const missTexts = missIndexes.map((i) => texts[i]);
      const openai = getOpenAI();
      const result = await openai.embeddings.create({ model, input: missTexts });

      // Step 3: write through cache + fill the answer array.
      const writes = result.data.map(async (entry, j) => {
        const idx = missIndexes[j];
        const vector = entry.embedding;
        dimension = vector.length;
        vectors[idx] = vector;
        await cacheCol.doc(hashes[idx]).set({
          vector,
          model,
          dimension,
          createdAt: new Date(),
        });
      });
      await Promise.all(writes);
    } else {
      // All hits — derive dimension from any cached vector.
      dimension = vectors[0]?.length ?? 0;
    }

    const finalVectors = vectors.map((v) => v ?? []);
    const response: EmbedResponse = {
      vectors: finalVectors,
      dimension,
      model,
      cacheHits: texts.length - missIndexes.length,
    };
    log.info("embedText completed", {
      uid,
      total: texts.length,
      hits: response.cacheHits,
      remaining: quota.remaining,
    });
    return response;
  }
);

function sha256(s: string): string {
  return createHash("sha256").update(s, "utf8").digest("hex");
}

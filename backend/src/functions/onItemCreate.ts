import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { getFirestore } from "firebase-admin/firestore";
import { log } from "../lib/log";

/**
 * Reactive trigger: when a new item lands in Firestore (synced from any
 * client), kick off background processing — extraction (if not done by the
 * client) and an embedding write to the cache so other devices reuse it.
 *
 * For v1 this is mostly a placeholder: the iOS client does extraction and
 * embedding locally before writing. We use this trigger to set up indexes
 * and audit fields.
 */
export const onItemCreate = onDocumentCreated(
  {
    region: "us-central1",
    document: "users/{uid}/items/{itemId}",
  },
  async (event) => {
    const { uid, itemId } = event.params;
    const data = event.data?.data();
    if (!data) return;

    const db = getFirestore();
    const ref = db.collection("users").doc(uid).collection("items").doc(itemId);

    const updates: Record<string, unknown> = {
      "processing.serverSeenAt": new Date(),
    };
    // Fill in derived fields that the client may have missed.
    if (!data.searchableText && (data.title || data.note || data.extractedText)) {
      updates.searchableText = [data.title, data.note, data.extractedText]
        .filter((s) => typeof s === "string" && s.length > 0)
        .join("\n");
    }
    await ref.set(updates, { merge: true });
    log.info("item created server-side", { uid, itemId });
  }
);

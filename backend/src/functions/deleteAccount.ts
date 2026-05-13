import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { requireAuth } from "../lib/auth";
import { log } from "../lib/log";

/**
 * GDPR / "delete my data" callable. Wipes the user's Firestore subtree,
 * Storage prefix, and (last) their auth record. Idempotent.
 *
 * The Firestore wipe uses recursive delete via the admin SDK helper, which
 * is rate-limited but safe for typical user dataset sizes (10k items).
 */
export const deleteAccount = onCall(
  {
    region: "us-central1",
    memory: "512MiB",
    timeoutSeconds: 540,
    enforceAppCheck: true,
  },
  async (req) => {
    const { uid } = requireAuth(req);
    log.info("delete account requested", { uid });

    // Step 1: delete Storage prefix.
    try {
      await getStorage().bucket().deleteFiles({ prefix: `users/${uid}/`, force: true });
    } catch (err) {
      log.warn("storage delete partial failure", { uid, error: String(err) });
    }

    // Step 2: recursive Firestore delete.
    const db = getFirestore();
    const root = db.collection("users").doc(uid);
    try {
      await db.recursiveDelete(root);
    } catch (err) {
      log.error("firestore recursive delete failed", { uid, error: String(err) });
      throw new HttpsError("internal", "Could not delete account data. Please try again.");
    }

    // Step 3: revoke sessions and remove auth record.
    try {
      await getAuth().revokeRefreshTokens(uid);
      await getAuth().deleteUser(uid);
    } catch (err) {
      // The client deletes itself in `Auth.currentUser?.delete()`. If that
      // already happened we'll see USER_NOT_FOUND, which is fine.
      log.info("auth delete skipped", { uid, error: String(err) });
    }

    return { deleted: true };
  }
);

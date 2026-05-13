import { CallableRequest, HttpsError } from "firebase-functions/v2/https";

/**
 * Helpers for authenticating callable requests. Every callable in this
 * codebase must enforce a verified user; App Check is also enforced via the
 * function definition (`enforceAppCheck: true`).
 */

export interface AuthedRequest<T> {
  uid: string;
  data: T;
  rawAuth: NonNullable<CallableRequest<T>["auth"]>;
}

export function requireAuth<T>(req: CallableRequest<T>): AuthedRequest<T> {
  if (!req.auth) {
    throw new HttpsError("unauthenticated", "Sign-in required.");
  }
  return { uid: req.auth.uid, data: req.data, rawAuth: req.auth };
}

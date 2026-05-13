/**
 * Cloud Functions entry point. Each export is exactly one function; we keep
 * them in separate files so we can deploy individually:
 *
 *   firebase deploy --only functions:embedText
 *
 * Naming convention: camelCase, matches the iOS callable names.
 */

import { initializeApp } from "firebase-admin/app";

initializeApp();

export { embedText } from "./functions/embedText";
export { extractUnfurl } from "./functions/extractUnfurl";
export { extractOCR } from "./functions/extractOCR";
export { extractTranscribe } from "./functions/extractTranscribe";
export { revenueCatWebhook } from "./functions/revenueCatWebhook";
export { stripeWebhook } from "./functions/stripeWebhook";
export { deleteAccount } from "./functions/deleteAccount";
export { onItemCreate } from "./functions/onItemCreate";

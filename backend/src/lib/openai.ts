import OpenAI from "openai";

let cached: OpenAI | undefined;

/**
 * Lazily-constructed OpenAI client. The API key is loaded from
 * `process.env.OPENAI_API_KEY` (set by `firebase functions:config:set
 * openai.key=...` for v1 config, or by `defineSecret` for v2). We don't
 * hardcode a default — a missing key should fail loudly at first call.
 */
export function getOpenAI(): OpenAI {
  if (cached) return cached;

  const key = process.env.OPENAI_API_KEY ?? process.env.OPENAI_KEY;
  if (!key) {
    throw new Error("OPENAI_API_KEY is not configured. Run firebase functions:secrets:set OPENAI_API_KEY.");
  }
  cached = new OpenAI({ apiKey: key });
  return cached;
}

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { requireAuth } from "../lib/auth";
import { getOpenAI } from "../lib/openai";
import { log } from "../lib/log";

const InputSchema = z.object({
  audio: z.string().refine((b) => b.length < 25 * 1024 * 1024, { message: "audio too large" }),
  mimeType: z.string(),
});

interface TranscribeResponse {
  text: string;
  model: string;
}

/**
 * Whisper-based audio transcription. The 25 MB cap mirrors OpenAI's own
 * limit; longer recordings should be chunked client-side.
 */
export const extractTranscribe = onCall(
  {
    region: "us-central1",
    memory: "1GiB",
    timeoutSeconds: 60,
    enforceAppCheck: true,
  },
  async (req): Promise<TranscribeResponse> => {
    const { uid, data } = requireAuth(req);
    const parsed = InputSchema.safeParse(data);
    if (!parsed.success) {
      throw new HttpsError("invalid-argument", parsed.error.message);
    }
    const { audio, mimeType } = parsed.data;

    const buffer = Buffer.from(audio, "base64");
    const ext = mimeTypeToExtension(mimeType);
    const file = new File([new Uint8Array(buffer)], `audio.${ext}`, { type: mimeType });

    const openai = getOpenAI();
    const transcription = await openai.audio.transcriptions.create({
      model: "whisper-1",
      file,
      response_format: "text",
    });
    // The OpenAI SDK types `transcription` as a discriminated union; when
    // `response_format: "text"` is used the runtime value is a plain string.
    const text = (typeof transcription === "string"
      ? transcription
      : (transcription as { text?: string }).text ?? ""
    ).trim();
    log.info("transcribe completed", { uid, length: text.length });
    return { text, model: "whisper-1" };
  }
);

function mimeTypeToExtension(mimeType: string): string {
  const lower = mimeType.toLowerCase();
  if (lower.includes("m4a")) return "m4a";
  if (lower.includes("mpeg")) return "mp3";
  if (lower.includes("wav")) return "wav";
  if (lower.includes("ogg")) return "ogg";
  if (lower.includes("webm")) return "webm";
  if (lower.includes("flac")) return "flac";
  return "m4a";
}

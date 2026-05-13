import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { requireAuth } from "../lib/auth";
import { getOpenAI } from "../lib/openai";
import { log } from "../lib/log";

const InputSchema = z.object({
  // Base64-encoded image bytes. Cap to 5 MB to avoid Functions memory blowups.
  image: z.string().refine((b) => b.length < 5 * 1024 * 1024, { message: "image too large" }),
  mimeType: z.string().optional(),
});

interface OCRResponse {
  text: string;
}

/**
 * Server-side OCR fallback. The iOS app prefers Vision (free, on-device);
 * this endpoint exists for non-iOS clients and as a backup. Uses the
 * OpenAI vision model to extract text — no PII other than the image
 * itself is sent.
 */
export const extractOCR = onCall(
  {
    region: "us-central1",
    memory: "1GiB",
    timeoutSeconds: 30,
    enforceAppCheck: true,
  },
  async (req): Promise<OCRResponse> => {
    const { uid, data } = requireAuth(req);
    const parsed = InputSchema.safeParse(data);
    if (!parsed.success) {
      throw new HttpsError("invalid-argument", parsed.error.message);
    }
    const { image, mimeType } = parsed.data;

    const openai = getOpenAI();
    const dataUrl = `data:${mimeType ?? "image/jpeg"};base64,${image}`;
    const completion = await openai.chat.completions.create({
      model: "gpt-4o-mini",
      messages: [
        {
          role: "system",
          content:
            "You are an OCR engine. Reply with only the literal text content of the image, " +
            "preserving line breaks. If the image has no text, reply with an empty string.",
        },
        {
          role: "user",
          content: [
            { type: "text", text: "Extract the text from this image." },
            { type: "image_url", image_url: { url: dataUrl } },
          ],
        },
      ],
      max_tokens: 1024,
    });
    const text = completion.choices[0]?.message?.content?.trim() ?? "";
    log.info("ocr completed", { uid, length: text.length });
    return { text };
  }
);

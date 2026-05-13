import { onCall, HttpsError } from "firebase-functions/v2/https";
import { z } from "zod";
import { requireAuth } from "../lib/auth";
import { log } from "../lib/log";

const InputSchema = z.object({
  url: z.string().url(),
});

interface UnfurlResponse {
  title?: string;
  description?: string;
  thumbnailURL?: string;
  siteName?: string;
  primaryText?: string;
}

/**
 * Best-effort URL preview. Tries oEmbed for known providers, falls back to
 * Open Graph + Twitter card meta tags, then to a body-text snippet. We do
 * NOT execute JavaScript — sites that require a browser will degrade to
 * the URL host as title.
 */
export const extractUnfurl = onCall(
  {
    region: "us-central1",
    memory: "256MiB",
    timeoutSeconds: 15,
    enforceAppCheck: true,
  },
  async (req) => {
    const { uid, data } = requireAuth(req);
    const parsed = InputSchema.safeParse(data);
    if (!parsed.success) {
      throw new HttpsError("invalid-argument", parsed.error.message);
    }

    const url = new URL(parsed.data.url);
    log.info("unfurl requested", { uid, host: url.hostname });

    try {
      const oembed = await tryOEmbed(url);
      if (oembed) return oembed;
    } catch (err) {
      log.warn("oEmbed failed", { error: String(err) });
    }

    try {
      const meta = await fetchMeta(url);
      return meta;
    } catch (err) {
      log.warn("meta-tag fetch failed", { error: String(err) });
      return { title: url.hostname, siteName: url.hostname };
    }
  }
);

async function tryOEmbed(url: URL): Promise<UnfurlResponse | null> {
  const provider = oEmbedProviderFor(url.hostname);
  if (!provider) return null;
  const endpoint = `${provider}?format=json&url=${encodeURIComponent(url.toString())}`;
  const res = await fetch(endpoint, { headers: { "user-agent": userAgent() } });
  if (!res.ok) return null;
  const json = (await res.json()) as Record<string, unknown>;
  return {
    title: typeof json.title === "string" ? json.title : undefined,
    description: typeof json.author_name === "string" ? `by ${json.author_name}` : undefined,
    thumbnailURL: typeof json.thumbnail_url === "string" ? json.thumbnail_url : undefined,
    siteName: typeof json.provider_name === "string" ? json.provider_name : url.hostname,
    primaryText: typeof json.html === "string" ? stripHtml(json.html) : undefined,
  };
}

function oEmbedProviderFor(host: string): string | null {
  if (host.includes("youtube.com") || host.includes("youtu.be")) {
    return "https://www.youtube.com/oembed";
  }
  if (host.includes("twitter.com") || host.endsWith("x.com")) {
    return "https://publish.twitter.com/oembed";
  }
  if (host.includes("vimeo.com")) {
    return "https://vimeo.com/api/oembed.json";
  }
  return null;
}

async function fetchMeta(url: URL): Promise<UnfurlResponse> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 8000);
  try {
    const res = await fetch(url.toString(), {
      headers: { "user-agent": userAgent(), accept: "text/html,*/*;q=0.8" },
      signal: controller.signal,
      redirect: "follow",
    });
    if (!res.ok) {
      return { title: url.hostname, siteName: url.hostname };
    }
    const text = (await res.text()).slice(0, 250_000);
    return {
      title: pickMeta(text, ["og:title", "twitter:title"]) ?? extractTagText(text, "title") ?? url.hostname,
      description: pickMeta(text, ["og:description", "twitter:description", "description"]),
      thumbnailURL: pickMeta(text, ["og:image", "twitter:image"]),
      siteName: pickMeta(text, ["og:site_name"]) ?? url.hostname,
      primaryText: extractReadableSnippet(text),
    };
  } finally {
    clearTimeout(timer);
  }
}

function pickMeta(html: string, names: string[]): string | undefined {
  for (const name of names) {
    const propRe = new RegExp(
      `<meta[^>]+(?:property|name)=["']${escapeRe(name)}["'][^>]+content=["']([^"']+)["']`,
      "i"
    );
    const altRe = new RegExp(
      `<meta[^>]+content=["']([^"']+)["'][^>]+(?:property|name)=["']${escapeRe(name)}["']`,
      "i"
    );
    const match = html.match(propRe) ?? html.match(altRe);
    if (match) return decodeHtmlEntities(match[1]);
  }
  return undefined;
}

function extractTagText(html: string, tag: string): string | undefined {
  const re = new RegExp(`<${tag}[^>]*>([\\s\\S]*?)<\\/${tag}>`, "i");
  const match = html.match(re);
  return match ? decodeHtmlEntities(match[1].trim()) : undefined;
}

function extractReadableSnippet(html: string): string | undefined {
  const stripped = stripHtml(html);
  if (!stripped) return undefined;
  return stripped.split(/\s+/).slice(0, 60).join(" ");
}

function stripHtml(html: string): string {
  return decodeHtmlEntities(html.replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/<style[\s\S]*?<\/style>/gi, "")
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim());
}

function decodeHtmlEntities(s: string): string {
  return s
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&nbsp;/g, " ");
}

function escapeRe(s: string): string {
  return s.replace(/[-/\\^$*+?.()|[\]{}]/g, "\\$&");
}

function userAgent(): string {
  return "Mozilla/5.0 (compatible; ScrollVaultBot/1.0; +https://scrollvault.app/bot)";
}

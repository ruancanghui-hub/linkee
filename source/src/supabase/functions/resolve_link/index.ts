// Deploy: `supabase functions deploy resolve_link --no-verify-jwt`
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

type Body = { url?: string };

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders() });
  }
  try {
    const body = (await req.json().catch(() => ({}))) as Body;
    const url = body.url?.trim();
    if (!url || !/^https?:\/\//i.test(url)) {
      return json({ error: "invalid_url" }, 400);
    }

    const res = await fetch(url, {
      redirect: "follow",
      headers: {
        "User-Agent":
          "Mozilla/5.0 (compatible; LianjiBot/1.0; +https://lianji.app)",
        Accept: "text/html,application/xhtml+xml",
      },
    });
    if (!res.ok) {
      return json({ error: "fetch_failed", status: res.status }, 502);
    }
    const html = await res.text();
    const title =
      meta(html, "og:title") ??
      meta(html, "twitter:title") ??
      titleTag(html);
    const description =
      meta(html, "og:description") ??
      meta(html, "twitter:description") ??
      meta(html, "description");
    const coverRaw = meta(html, "og:image") ?? meta(html, "twitter:image");
    const coverUrl = absolutizeImageUrl(coverRaw, url);

    if (!title) {
      return json({ error: "no_metadata" }, 422);
    }
    return json({
      title: clean(title),
      description: description ? clean(description) : null,
      coverUrl: coverUrl ?? null,
    });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});

function meta(html: string, key: string): string | null {
  const patterns = [
    new RegExp(
      `<meta[^>]+(?:property|name)=["']${escapeReg(key)}["'][^>]+content=["']([^"']+)["']`,
      "i",
    ),
    new RegExp(
      `<meta[^>]+content=["']([^"']+)["'][^>]+(?:property|name)=["']${escapeReg(key)}["']`,
      "i",
    ),
  ];
  for (const re of patterns) {
    const m = html.match(re);
    if (m?.[1]) return decodeEntities(m[1]);
  }
  return null;
}

function titleTag(html: string): string | null {
  const m = html.match(/<title[^>]*>([^<]+)<\/title>/i);
  return m?.[1] ? decodeEntities(m[1]) : null;
}

function clean(s: string): string {
  return s.replace(/\s+/g, " ").trim();
}

function absolutizeImageUrl(
  imageUrl: string | null,
  pageUrl: string,
): string | null {
  if (!imageUrl || !imageUrl.trim()) return null;
  const trimmed = imageUrl.trim();
  if (/^https?:\/\//i.test(trimmed)) return trimmed;
  if (trimmed.startsWith("//")) return `https:${trimmed}`;
  try {
    return new URL(trimmed, pageUrl).href;
  } catch {
    return trimmed;
  }
}

function decodeEntities(s: string): string {
  return s
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'");
}

function escapeReg(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function corsHeaders(): HeadersInit {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, x-client-info, apikey, content-type",
  };
}

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...corsHeaders() },
  });
}

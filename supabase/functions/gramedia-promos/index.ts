// My-Lib Edge Function: gramedia-promos
// Fetches Gramedia.com official read-only /ai/promos and /ai/flash-sale
// JSON endpoints and returns a clean, normalized response.

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
  "Cache-Control": "public, max-age=300",
};

const REQUEST_TIMEOUT_MS = 10_000;
const USER_AGENT = "My-Lib/1.0 (+https://github.com/kejulipat/My-Lib)";

interface NormalizedPromo {
  title: string;
  period: string | null;
  url: string | null;
  image_url: string | null;
}

interface NormalizedFlashSaleProduct {
  title: string;
  slug: string | null;
  product_url: string | null;
  cover_url: string | null;
  author: string | null;
  format: string | null;
  current_price: number | null;
  original_price: number | null;
  discount_percent: number;
  currency: string;
  in_stock: boolean;
}

function toNumber(val: unknown): number | null {
  if (typeof val === "number" && Number.isFinite(val)) return val;
  if (typeof val === "string") {
    const n = Number(val.replace(/[^\d.-]/g, ""));
    return Number.isFinite(n) ? n : null;
  }
  return null;
}

function upgradeHttps(url: unknown): string | null {
  if (typeof url !== "string" || !url.trim()) return null;
  return url.replace(/^http:\/\//i, "https://");
}

async function fetchJson(url: string): Promise<{
  ok: boolean;
  data: unknown;
  error: string | null;
}> {
  try {
    const res = await fetch(url, {
      headers: {
        "User-Agent": USER_AGENT,
        Accept: "application/json",
      },
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
    if (!res.ok) {
      return { ok: false, data: null, error: `HTTP ${res.status}` };
    }
    const data = await res.json();
    return { ok: true, data, error: null };
  } catch (err) {
    return {
      ok: false,
      data: null,
      error: err instanceof Error ? err.message : "Network error",
    };
  }
}

function normalizePromos(raw: unknown): NormalizedPromo[] {
  const list = Array.isArray((raw as { promos?: unknown })?.promos)
    ? ((raw as { promos: Array<Record<string, unknown>> }).promos)
    : Array.isArray(raw)
      ? (raw as Array<Record<string, unknown>>)
      : [];

  return list
    .filter((item) => item && typeof item.title === "string")
    .map((item) => ({
      title: String(item.title).trim(),
      period: typeof item.period === "string" ? item.period.trim() : null,
      url: upgradeHttps(item.url),
      image_url: upgradeHttps(item.image ?? item.image_url),
    }));
}

function normalizeFlashSale(raw: unknown): {
  active: boolean;
  products: NormalizedFlashSaleProduct[];
} {
  const obj = (raw ?? {}) as {
    active?: unknown;
    products?: unknown;
  };
  const active = Boolean(obj.active);
  const rawProducts = Array.isArray(obj.products)
    ? (obj.products as Array<Record<string, unknown>>)
    : [];

  const products: NormalizedFlashSaleProduct[] = rawProducts
    .filter((item) => item && typeof item.title === "string")
    .map((item) => {
      const price = (item.price as Record<string, unknown> | undefined) ?? {};
      const current = toNumber(price.current ?? item.current_price);
      const original =
        toNumber(price.original ?? item.original_price) ?? current;
      let discountPct = toNumber(
        price.discount_percent ?? item.discount_percent,
      );
      if (discountPct === null) {
        discountPct =
          current !== null && original !== null && original > current
            ? Math.round(((original - current) / original) * 100)
            : 0;
      }

      const slug = typeof item.slug === "string" ? item.slug : null;
      return {
        title: String(item.title).trim(),
        slug,
        product_url:
          upgradeHttps(item.url) ??
          (slug ? `https://www.gramedia.com/products/${slug}` : null),
        cover_url: upgradeHttps(item.image ?? item.image_url),
        author: typeof item.author === "string" ? item.author : null,
        format: typeof item.format === "string" ? item.format : null,
        current_price: current,
        original_price: original,
        discount_percent: discountPct,
        currency: typeof price.currency === "string" ? price.currency : "IDR",
        in_stock: Boolean(item.in_stock ?? true),
      };
    });

  return { active, products };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "GET") {
    return new Response(
      JSON.stringify({ error: "Method not allowed. Use GET." }),
      { status: 405, headers: CORS_HEADERS },
    );
  }

  const [promosRes, flashSaleRes] = await Promise.all([
    fetchJson("https://www.gramedia.com/ai/promos"),
    fetchJson("https://www.gramedia.com/ai/flash-sale"),
  ]);

  const promos = promosRes.ok ? normalizePromos(promosRes.data) : [];
  const flashSale = flashSaleRes.ok
    ? normalizeFlashSale(flashSaleRes.data)
    : { active: false, products: [] };

  const ok = promosRes.ok || flashSaleRes.ok;
  return new Response(
    JSON.stringify({
      ok,
      fetched_at: new Date().toISOString(),
      promos,
      flash_sale: flashSale,
      errors: {
        promos: promosRes.error,
        flash_sale: flashSaleRes.error,
      },
    }),
    {
      status: ok ? 200 : 502,
      headers: CORS_HEADERS,
    },
  );
});

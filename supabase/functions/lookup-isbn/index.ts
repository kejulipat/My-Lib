// My-Lib Edge Function: lookup-isbn
// Lookup chain:
//   1. Google Books API (by ISBN or title query)
//   2. Open Library API fallback
//   3. AniList GraphQL API (when category is comic/manga/light_novel or title lookup)
//   4. Gramedia.com official read-only JSON endpoint (/ai/search?q=<resolved_title>)
//      IMPORTANT: Never queries Gramedia by ISBN directly (known to return empty results).

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

const REQUEST_TIMEOUT_MS = 10_000;
const USER_AGENT = "My-Lib/1.0 (+https://github.com/kejulipat/My-Lib)";

type MetadataSource =
  | "google_books"
  | "open_library"
  | "anilist"
  | "gramedia"
  | "manual";

interface GramediaOffer {
  title: string;
  slug: string | null;
  sku: string | null;
  author: string | null;
  format: string | null;
  product_url: string;
  cover_url: string | null;
  current_price: number | null;
  original_price: number | null;
  discount_percent: number;
  currency: string;
  in_stock: boolean;
  total_sold: string | null;
}

interface LookupResult {
  title: string | null;
  subtitle: string | null;
  authors: string | null;
  publisher: string | null;
  isbn_13: string | null;
  isbn_10: string | null;
  category: string;
  genre: string | null;
  page_count: number | null;
  total_volumes: number | null;
  publish_year: number | null;
  language: string | null;
  format: string | null;
  synopsis: string | null;
  cover_url: string | null;
  cover_candidates: {
    gramedia: string | null;
    google_books: string | null;
    open_library: string | null;
    anilist: string | null;
  };
  metadata_source: MetadataSource;
  sources_tried: string[];
  gramedia: {
    query_used: string | null;
    best_match: GramediaOffer | null;
    matches: GramediaOffer[];
  };
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: CORS_HEADERS,
  });
}

function cleanIsbn(raw?: string | null): string | null {
  if (!raw) return null;
  const cleaned = raw.replace(/[^0-9Xx]/g, "").toUpperCase();
  if (cleaned.length === 10 || cleaned.length === 13) return cleaned;
  return null;
}

function isIsbnLike(raw?: string | null): boolean {
  if (!raw) return false;
  const stripped = raw.replace(/[\s-]/g, "");
  return /^\d{9}[\dXx]$/.test(stripped) || /^(97[89])?\d{10}$/.test(stripped);
}

function upgradeHttps(url?: string | null): string | null {
  if (!url) return null;
  return url.replace(/^http:\/\//i, "https://");
}

function parseYear(raw?: string | number | null): number | null {
  if (typeof raw === "number" && Number.isFinite(raw)) {
    return raw >= 1000 && raw <= 2100 ? Math.trunc(raw) : null;
  }
  if (typeof raw === "string") {
    const match = raw.match(/\b(1[89]\d{2}|20\d{2}|2100)\b/);
    return match ? Number(match[1]) : null;
  }
  return null;
}

function stripHtml(raw?: string | null): string | null {
  if (!raw) return null;
  const cleaned = raw
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<[^>]+>/g, "")
    .replace(/\s+\n/g, "\n")
    .trim();
  return cleaned || null;
}

function toNumber(val: unknown): number | null {
  if (typeof val === "number" && Number.isFinite(val)) return val;
  if (typeof val === "string") {
    const n = Number(val.replace(/[^\d.-]/g, ""));
    return Number.isFinite(n) ? n : null;
  }
  return null;
}

async function fetchJson(
  url: string,
  init: RequestInit = {},
): Promise<unknown | null> {
  try {
    const res = await fetch(url, {
      ...init,
      headers: {
        "User-Agent": USER_AGENT,
        Accept: "application/json",
        ...(init.headers ?? {}),
      },
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
    if (!res.ok) return null;
    return await res.json();
  } catch {
    return null;
  }
}

async function lookupGoogleBooks(
  isbn: string | null,
  query: string | null,
): Promise<Partial<LookupResult> | null> {
  const q = isbn ? `isbn:${isbn}` : query;
  if (!q) return null;
  const url = `https://www.googleapis.com/books/v1/volumes?q=${encodeURIComponent(q)}&maxResults=5`;
  const data = (await fetchJson(url)) as {
    items?: Array<{ volumeInfo?: Record<string, unknown> }>;
  } | null;
  const info = data?.items?.[0]?.volumeInfo;
  if (!info) return null;

  const identifiers = Array.isArray(info.industryIdentifiers)
    ? (info.industryIdentifiers as Array<{ type?: string; identifier?: string }>)
    : [];
  const isbn13 =
    identifiers.find((x) => x.type === "ISBN_13")?.identifier ?? null;
  const isbn10 =
    identifiers.find((x) => x.type === "ISBN_10")?.identifier ?? null;
  const authors = Array.isArray(info.authors)
    ? (info.authors as string[]).filter(Boolean).join(", ")
    : null;
  const categories = Array.isArray(info.categories)
    ? (info.categories as string[]).filter(Boolean).join(", ")
    : null;
  const imageLinks = info.imageLinks as
    | { thumbnail?: string; smallThumbnail?: string }
    | undefined;
  const cover = upgradeHttps(
    imageLinks?.thumbnail ?? imageLinks?.smallThumbnail ?? null,
  );

  return {
    title: typeof info.title === "string" ? info.title : null,
    subtitle: typeof info.subtitle === "string" ? info.subtitle : null,
    authors: authors || null,
    publisher: typeof info.publisher === "string" ? info.publisher : null,
    isbn_13: cleanIsbn(isbn13) ?? (isbn?.length === 13 ? isbn : null),
    isbn_10: cleanIsbn(isbn10) ?? (isbn?.length === 10 ? isbn : null),
    genre: categories || null,
    page_count: toNumber(info.pageCount),
    publish_year: parseYear(info.publishedDate as string | undefined),
    language: typeof info.language === "string" ? info.language : null,
    synopsis:
      typeof info.description === "string" ? stripHtml(info.description) : null,
    cover_url: cover,
    metadata_source: "google_books",
  };
}

async function lookupOpenLibrary(
  isbn: string | null,
  query: string | null,
): Promise<Partial<LookupResult> | null> {
  if (isbn) {
    const bibkey = `ISBN:${isbn}`;
    const url = `https://openlibrary.org/api/books?bibkeys=${encodeURIComponent(bibkey)}&format=json&jscmd=data`;
    const data = (await fetchJson(url)) as Record<
      string,
      Record<string, unknown>
    > | null;
    const entry = data?.[bibkey];
    if (entry) {
      const authors = Array.isArray(entry.authors)
        ? (entry.authors as Array<{ name?: string }>)
            .map((a) => a.name)
            .filter(Boolean)
            .join(", ")
        : null;
      const publishers = Array.isArray(entry.publishers)
        ? (entry.publishers as Array<{ name?: string }>)
            .map((p) => p.name)
            .filter(Boolean)
            .join(", ")
        : null;
      const subjects = Array.isArray(entry.subjects)
        ? (entry.subjects as Array<{ name?: string }>)
            .slice(0, 4)
            .map((s) => s.name)
            .filter(Boolean)
            .join(", ")
        : null;
      const coverObj = entry.cover as
        | { large?: string; medium?: string; small?: string }
        | undefined;
      const ids = entry.identifiers as
        | { isbn_13?: string[]; isbn_10?: string[] }
        | undefined;

      return {
        title: typeof entry.title === "string" ? entry.title : null,
        subtitle: typeof entry.subtitle === "string" ? entry.subtitle : null,
        authors: authors || null,
        publisher: publishers || null,
        isbn_13:
          cleanIsbn(ids?.isbn_13?.[0]) ?? (isbn.length === 13 ? isbn : null),
        isbn_10:
          cleanIsbn(ids?.isbn_10?.[0]) ?? (isbn.length === 10 ? isbn : null),
        genre: subjects || null,
        page_count: toNumber(entry.number_of_pages),
        publish_year: parseYear(entry.publish_date as string | undefined),
        cover_url: upgradeHttps(
          coverObj?.large ?? coverObj?.medium ?? coverObj?.small ?? null,
        ),
        metadata_source: "open_library",
      };
    }
  }

  if (query && !isIsbnLike(query)) {
    const url = `https://openlibrary.org/search.json?q=${encodeURIComponent(query)}&limit=5`;
    const data = (await fetchJson(url)) as {
      docs?: Array<Record<string, unknown>>;
    } | null;
    const doc = data?.docs?.[0];
    if (!doc) return null;

    const authors = Array.isArray(doc.author_name)
      ? (doc.author_name as string[]).filter(Boolean).join(", ")
      : null;
    const publisher = Array.isArray(doc.publisher)
      ? (doc.publisher as string[])[0] ?? null
      : null;
    const coverId = toNumber(doc.cover_i);
    const isbns = Array.isArray(doc.isbn) ? (doc.isbn as string[]) : [];

    return {
      title: typeof doc.title === "string" ? doc.title : null,
      authors: authors || null,
      publisher,
      isbn_13: cleanIsbn(isbns.find((x) => x.replace(/\D/g, "").length === 13)),
      isbn_10: cleanIsbn(isbns.find((x) => x.replace(/\D/g, "").length === 10)),
      page_count: toNumber(doc.number_of_pages_median),
      publish_year: parseYear(doc.first_publish_year as number | undefined),
      cover_url: coverId
        ? `https://covers.openlibrary.org/b/id/${coverId}-L.jpg`
        : null,
      metadata_source: "open_library",
    };
  }

  return null;
}

async function lookupAniList(
  searchTitle: string,
): Promise<Partial<LookupResult> | null> {
  if (!searchTitle || isIsbnLike(searchTitle)) return null;

  const gql = `
    query ($search: String) {
      Media(search: $search, type: MANGA) {
        id
        format
        title { romaji english native }
        description(asHtml: false)
        genres
        volumes
        startDate { year }
        coverImage { extraLarge large }
        staff(perPage: 5) {
          edges {
            role
            node { name { full } }
          }
        }
      }
    }
  `;

  const data = (await fetchJson("https://graphql.anilist.co", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query: gql, variables: { search: searchTitle } }),
  })) as {
    data?: {
      Media?: {
        format?: string;
        title?: { romaji?: string; english?: string; native?: string };
        description?: string;
        genres?: string[];
        volumes?: number;
        startDate?: { year?: number };
        coverImage?: { extraLarge?: string; large?: string };
        staff?: {
          edges?: Array<{ role?: string; node?: { name?: { full?: string } } }>;
        };
      };
    };
  } | null;

  const media = data?.data?.Media;
  if (!media) return null;

  const staffNames = (media.staff?.edges ?? [])
    .filter((e) => {
      const role = (e.role ?? "").toLowerCase();
      return role.includes("story") || role.includes("art") || role === "";
    })
    .map((e) => e.node?.name?.full)
    .filter((n): n is string => Boolean(n));
  const uniqueAuthors = [...new Set(staffNames)].join(", ");

  const title =
    media.title?.english ?? media.title?.romaji ?? media.title?.native ?? null;
  const genre = Array.isArray(media.genres) ? media.genres.join(", ") : null;

  return {
    title,
    authors: uniqueAuthors || null,
    genre: genre || null,
    total_volumes: toNumber(media.volumes),
    publish_year: parseYear(media.startDate?.year ?? null),
    synopsis: stripHtml(media.description),
    cover_url: upgradeHttps(
      media.coverImage?.extraLarge ?? media.coverImage?.large ?? null,
    ),
    metadata_source: "anilist",
  };
}

function scoreGramediaMatch(
  offer: GramediaOffer,
  resolvedTitle: string,
): number {
  const target = resolvedTitle.toLowerCase().trim();
  const title = offer.title.toLowerCase().trim();
  let score = 0;

  if (offer.in_stock) score += 20;
  if (title === target) score += 50;
  else if (title.startsWith(target)) score += 30;
  else if (title.includes(target)) score += 20;

  const tokens = target.split(/\s+/).filter((t) => t.length >= 2);
  for (const token of tokens) {
    if (title.includes(token)) score += 5;
  }

  // Prefer Indonesian editions when prices are significantly lower or tagged
  if (offer.current_price !== null && offer.current_price > 0) {
    score += 5;
  }
  if (offer.cover_url && offer.cover_url.includes("cdn.gramedia.com")) {
    score += 5;
  }

  return score;
}

async function lookupGramediaByTitle(
  resolvedTitle: string,
): Promise<{ best: GramediaOffer | null; matches: GramediaOffer[] }> {
  const trimmed = resolvedTitle.trim();
  // Guard: never search Gramedia by ISBN directly (known empty response).
  if (!trimmed || isIsbnLike(trimmed)) {
    return { best: null, matches: [] };
  }

  const url = `https://www.gramedia.com/ai/search?q=${encodeURIComponent(trimmed)}`;
  const data = (await fetchJson(url)) as {
    results?: Array<Record<string, unknown>>;
  } | null;

  const rawResults = Array.isArray(data?.results) ? data.results : [];
  const matches: GramediaOffer[] = rawResults.slice(0, 8).map((item) => {
    const price = (item.price as Record<string, unknown> | undefined) ?? {};
    const current = toNumber(price.current ?? item.current_price);
    const original = toNumber(price.original ?? item.original_price) ?? current;
    let discountPct = toNumber(price.discount_percent ?? item.discount_percent);
    if (discountPct === null) {
      discountPct =
        current !== null && original !== null && original > current
          ? Math.round(((original - current) / original) * 100)
          : 0;
    }

    return {
      title: String(item.title ?? ""),
      slug: typeof item.slug === "string" ? item.slug : null,
      sku: typeof item.sku === "string" ? item.sku : null,
      author: typeof item.author === "string" ? item.author : null,
      format: typeof item.format === "string" ? item.format : null,
      product_url:
        typeof item.url === "string"
          ? item.url
          : typeof item.slug === "string"
            ? `https://www.gramedia.com/products/${item.slug}`
            : "https://www.gramedia.com",
      cover_url: upgradeHttps(
        typeof item.image === "string" ? item.image : null,
      ),
      current_price: current,
      original_price: original,
      discount_percent: discountPct,
      currency:
        typeof price.currency === "string" ? price.currency : "IDR",
      in_stock: Boolean(item.in_stock ?? true),
      total_sold:
        typeof item.total_sold === "string" && item.total_sold
          ? item.total_sold
          : null,
    };
  });

  if (matches.length === 0) {
    return { best: null, matches: [] };
  }

  const ranked = [...matches].sort(
    (a, b) =>
      scoreGramediaMatch(b, trimmed) - scoreGramediaMatch(a, trimmed),
  );
  return { best: ranked[0], matches: ranked.slice(0, 5) };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "GET" && req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed. Use GET or POST." }, 405);
  }

  try {
    let rawIsbn: string | null = null;
    let rawQuery: string | null = null;
    let rawCategory = "book";

    if (req.method === "GET") {
      const url = new URL(req.url);
      rawIsbn = url.searchParams.get("isbn");
      rawQuery = url.searchParams.get("q");
      rawCategory = (url.searchParams.get("category") ?? "book").toLowerCase();
    } else {
      const body = (await req.json().catch(() => ({}))) as {
        isbn?: string;
        q?: string;
        category?: string;
      };
      rawIsbn = body.isbn ?? null;
      rawQuery = body.q ?? null;
      rawCategory = (body.category ?? "book").toLowerCase();
    }

    // If caller accidentally passes an ISBN in `q`, treat it as ISBN so Gramedia is never queried by ISBN.
    let isbn = cleanIsbn(rawIsbn);
    let query = rawQuery?.trim() || null;
    if (!isbn && query && isIsbnLike(query)) {
      isbn = cleanIsbn(query);
      query = null;
    }

    if (!isbn && !query) {
      return jsonResponse(
        { error: "Provide at least one parameter: isbn or q" },
        400,
      );
    }

    const sourcesTried: string[] = [];
    const coverCandidates = {
      gramedia: null as string | null,
      google_books: null as string | null,
      open_library: null as string | null,
      anilist: null as string | null,
    };

    // 1. Google Books API
    sourcesTried.push("google_books");
    const google = await lookupGoogleBooks(isbn, query);
    if (google?.cover_url) coverCandidates.google_books = google.cover_url;

    // 2. Open Library API fallback (run when Google Books missed title or key fields)
    let openLib: Partial<LookupResult> | null = null;
    if (!google?.title || !google?.publisher || !google?.cover_url) {
      sourcesTried.push("open_library");
      openLib = await lookupOpenLibrary(isbn, query);
      if (openLib?.cover_url) coverCandidates.open_library = openLib.cover_url;
    }

    let resolvedTitle = google?.title ?? openLib?.title ?? query ?? null;

    // 3. AniList GraphQL API (for comic/manga/light_novel or title lookup fallback)
    const isMangaCategory = ["comic", "manga", "light_novel"].includes(
      rawCategory,
    );
    let aniList: Partial<LookupResult> | null = null;
    const shouldQueryAniList =
      (isMangaCategory && Boolean(resolvedTitle)) ||
      (Boolean(query) && !google?.title && !openLib?.title);

    if (shouldQueryAniList && resolvedTitle && !isIsbnLike(resolvedTitle)) {
      sourcesTried.push("anilist");
      aniList = await lookupAniList(resolvedTitle);
      if (aniList?.cover_url) coverCandidates.anilist = aniList.cover_url;
      if (!resolvedTitle && aniList?.title) resolvedTitle = aniList.title;
    }

    // 4. Gramedia.com /ai/search strictly by resolved title (NEVER by ISBN)
    let gramediaRes: { best: GramediaOffer | null; matches: GramediaOffer[] } =
      { best: null, matches: [] };
    const gramediaQuery =
      resolvedTitle && !isIsbnLike(resolvedTitle) ? resolvedTitle : null;
    if (gramediaQuery) {
      sourcesTried.push("gramedia");
      gramediaRes = await lookupGramediaByTitle(gramediaQuery);
      if (gramediaRes.best?.cover_url) {
        coverCandidates.gramedia = gramediaRes.best.cover_url;
      }
    }

    // Cover priority per PROJECT_PLAN.md §C2:
    //   1. Gramedia CDN (Indonesian edition)
    //   2. Google Books / Open Library Covers API
    //   3. AniList
    const bestCover =
      coverCandidates.gramedia ??
      coverCandidates.google_books ??
      coverCandidates.open_library ??
      coverCandidates.anilist ??
      null;

    const primarySource: MetadataSource = google?.title
      ? "google_books"
      : openLib?.title
        ? "open_library"
        : aniList?.title
          ? "anilist"
          : gramediaRes.best
            ? "gramedia"
            : "manual";

    const result: LookupResult = {
      title:
        google?.title ??
        openLib?.title ??
        aniList?.title ??
        gramediaRes.best?.title ??
        null,
      subtitle: google?.subtitle ?? openLib?.subtitle ?? null,
      authors:
        google?.authors ??
        openLib?.authors ??
        aniList?.authors ??
        gramediaRes.best?.author ??
        null,
      publisher: google?.publisher ?? openLib?.publisher ?? null,
      isbn_13:
        google?.isbn_13 ??
        openLib?.isbn_13 ??
        (isbn?.length === 13 ? isbn : null),
      isbn_10:
        google?.isbn_10 ??
        openLib?.isbn_10 ??
        (isbn?.length === 10 ? isbn : null),
      category: rawCategory,
      genre: aniList?.genre ?? google?.genre ?? openLib?.genre ?? null,
      page_count: google?.page_count ?? openLib?.page_count ?? null,
      total_volumes: aniList?.total_volumes ?? null,
      publish_year:
        google?.publish_year ??
        openLib?.publish_year ??
        aniList?.publish_year ??
        null,
      language: google?.language ?? (gramediaRes.best ? "id" : null),
      format: gramediaRes.best?.format ?? null,
      synopsis:
        google?.synopsis ?? aniList?.synopsis ?? openLib?.synopsis ?? null,
      cover_url: bestCover,
      cover_candidates: coverCandidates,
      metadata_source: primarySource,
      sources_tried: sourcesTried,
      gramedia: {
        query_used: gramediaQuery,
        best_match: gramediaRes.best,
        matches: gramediaRes.matches,
      },
    };

    const found = Boolean(result.title || result.gramedia.best_match);
    return jsonResponse({ found, data: result }, found ? 200 : 404);
  } catch (err) {
    const message = err instanceof Error ? err.message : "Internal lookup error";
    return jsonResponse({ found: false, error: message }, 500);
  }
});

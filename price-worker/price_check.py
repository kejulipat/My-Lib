#!/usr/bin/env python3
"""My-Lib Gramedia Price Checker Worker (pure Python 3.14 stdlib, zero external deps).

Modes:
  --dry-run   Fetch live Gramedia /ai/search, /ai/flash-sale, and /ai/promos
              without requiring Supabase credentials.
  (default)   Read SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY from environment,
              check active Gramedia wishlist_links, update current/original prices,
              append price_history rows, and create notifications when
              current_price <= target_price.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from typing import Any

USER_AGENT = "My-Lib-PriceWorker/1.0 (+https://github.com/kejulipat/My-Lib)"
TIMEOUT_SECONDS = 15
GRAMEDIA_BASE = "https://www.gramedia.com/ai"

DEFAULT_DRY_RUN_QUERIES = [
    "Atomic Habits",
    "One Piece",
    "Filosofi Teras",
]


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def is_isbn_like(value: str) -> bool:
    stripped = re.sub(r"[\s-]", "", value.strip())
    return bool(re.fullmatch(r"\d{9}[\dXx]", stripped) or re.fullmatch(r"(97[89])?\d{10}", stripped))


def format_idr(amount: float | int | None) -> str:
    if amount is None:
        return "-"
    return f"Rp{int(round(amount)):,}".replace(",", ".")


def http_json(
    url: str,
    method: str = "GET",
    headers: dict[str, str] | None = None,
    payload: Any = None,
) -> Any:
    req_headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/json",
    }
    if headers:
        req_headers.update(headers)

    data = None
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        req_headers.setdefault("Content-Type", "application/json")

    req = urllib.request.Request(url, data=data, headers=req_headers, method=method)
    with urllib.request.urlopen(req, timeout=TIMEOUT_SECONDS) as resp:
        raw = resp.read().decode("utf-8", errors="replace")
        return json.loads(raw) if raw.strip() else None


def normalize_product(item: dict[str, Any]) -> dict[str, Any]:
    price = item.get("price") if isinstance(item.get("price"), dict) else {}
    current = price.get("current", item.get("current_price"))
    original = price.get("original", item.get("original_price", current))
    discount = price.get("discount_percent", item.get("discount_percent"))
    if discount is None and current is not None and original and original > current:
        discount = round(((original - current) / original) * 100, 2)

    slug = item.get("slug")
    url = item.get("url") or (f"https://www.gramedia.com/products/{slug}" if slug else None)

    return {
        "title": str(item.get("title", "")).strip(),
        "slug": slug,
        "url": url,
        "author": item.get("author"),
        "format": item.get("format"),
        "image": item.get("image"),
        "current_price": current,
        "original_price": original,
        "discount_pct": float(discount or 0),
        "currency": price.get("currency", "IDR"),
        "in_stock": bool(item.get("in_stock", True)),
    }


def gramedia_search(query: str) -> list[dict[str, Any]]:
    cleaned = query.strip()
    # Gramedia /ai/search returns empty results for ISBN queries; only search by title.
    if not cleaned or is_isbn_like(cleaned):
        return []
    url = f"{GRAMEDIA_BASE}/search?q={urllib.parse.quote(cleaned)}"
    data = http_json(url) or {}
    results = data.get("results") if isinstance(data, dict) else []
    if not isinstance(results, list):
        return []
    return [normalize_product(r) for r in results if isinstance(r, dict)]


def gramedia_flash_sale() -> dict[str, Any]:
    data = http_json(f"{GRAMEDIA_BASE}/flash-sale") or {}
    if not isinstance(data, dict):
        return {"active": False, "products": []}
    products = data.get("products") if isinstance(data.get("products"), list) else []
    return {
        "active": bool(data.get("active", False)),
        "products": [normalize_product(p) for p in products if isinstance(p, dict)],
    }


def gramedia_promos() -> list[dict[str, Any]]:
    data = http_json(f"{GRAMEDIA_BASE}/promos") or {}
    promos = data.get("promos") if isinstance(data, dict) else []
    if not isinstance(promos, list):
        return []
    return [
        {
            "title": str(p.get("title", "")).strip(),
            "period": p.get("period"),
            "url": p.get("url"),
            "image": p.get("image"),
        }
        for p in promos
        if isinstance(p, dict) and p.get("title")
    ]


def pick_best_product(
    results: list[dict[str, Any]],
    slug: str | None = None,
    query: str = "",
) -> dict[str, Any] | None:
    if not results:
        return None
    if slug:
        for item in results:
            if item.get("slug") == slug:
                return item

    target = query.lower().strip()

    def score(item: dict[str, Any]) -> int:
        s = 0
        if item.get("in_stock"):
            s += 20
        title = item.get("title", "").lower()
        if target and title == target:
            s += 50
        elif target and title.startswith(target):
            s += 30
        elif target and target in title:
            s += 15
        for tok in target.split():
            if len(tok) >= 2 and tok in title:
                s += 5
        return s

    return sorted(results, key=score, reverse=True)[0]


def run_dry_run(queries: list[str]) -> int:
    print(f"[dry-run] My-Lib Gramedia Price Worker ({utc_now_iso()})")
    errors = 0

    for q in queries:
        print(f"\n--- /ai/search?q={q} ---")
        try:
            items = gramedia_search(q)
            if not items:
                print("  (no results)")
                continue
            for item in items[:3]:
                stock = "in stock" if item["in_stock"] else "out of stock"
                print(
                    f"  - {item['title']} | {format_idr(item['current_price'])} "
                    f"(orig {format_idr(item['original_price'])}, -{item['discount_pct']:.0f}%) "
                    f"| {item.get('format') or '-'} | {stock}"
                )
        except Exception as exc:
            errors += 1
            print(f"  ERROR: {exc}", file=sys.stderr)

    print("\n--- /ai/flash-sale ---")
    try:
        fs = gramedia_flash_sale()
        print(f"  active={fs['active']}, products={len(fs['products'])}")
        for item in fs["products"][:5]:
            print(f"  - {item['title']} | {format_idr(item['current_price'])} (-{item['discount_pct']:.0f}%)")
    except Exception as exc:
        errors += 1
        print(f"  ERROR: {exc}", file=sys.stderr)

    print("\n--- /ai/promos ---")
    try:
        promos = gramedia_promos()
        print(f"  count={len(promos)}")
        for promo in promos[:5]:
            print(f"  - {promo['title']} ({promo.get('period') or 'periode tidak tersedia'})")
    except Exception as exc:
        errors += 1
        print(f"  ERROR: {exc}", file=sys.stderr)

    print(f"\n[dry-run] completed with {errors} error(s).")
    return 1 if errors else 0


class SupabaseRestClient:
    def __init__(self, base_url: str, service_role_key: str) -> None:
        self.rest_url = f"{base_url.rstrip('/')}/rest/v1"
        self.headers = {
            "apikey": service_role_key,
            "Authorization": f"Bearer {service_role_key}",
            "Prefer": "return=minimal",
        }

    def get_gramedia_wishlist_links(self) -> list[dict[str, Any]]:
        query = urllib.parse.urlencode(
            {
                "select": "id,user_id,item_id,store_name,product_url,gramedia_slug,search_query,target_price,current_price,notify_enabled,items(title)",
                "store_name": "eq.gramedia",
                "deleted_at": "is.null",
            }
        )
        url = f"{self.rest_url}/wishlist_links?{query}"
        data = http_json(url, headers={**self.headers, "Prefer": ""})
        return data if isinstance(data, list) else []

    def update_wishlist_link(self, link_id: str, patch: dict[str, Any]) -> None:
        query = urllib.parse.urlencode({"id": f"eq.{link_id}"})
        http_json(
            f"{self.rest_url}/wishlist_links?{query}",
            method="PATCH",
            headers=self.headers,
            payload=patch,
        )

    def insert_price_history(self, row: dict[str, Any]) -> None:
        http_json(
            f"{self.rest_url}/price_history",
            method="POST",
            headers=self.headers,
            payload=row,
        )

    def insert_notification(self, row: dict[str, Any]) -> None:
        http_json(
            f"{self.rest_url}/notifications",
            method="POST",
            headers=self.headers,
            payload=row,
        )


def run_supabase_sync() -> int:
    supabase_url = os.environ.get("SUPABASE_URL", "").strip()
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not supabase_url or not service_key:
        print(
            "ERROR: Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY. "
            "Use --dry-run to test Gramedia endpoints without Supabase.",
            file=sys.stderr,
        )
        return 2

    client = SupabaseRestClient(supabase_url, service_key)
    links = client.get_gramedia_wishlist_links()
    print(f"[worker] Found {len(links)} active Gramedia wishlist link(s).")

    updated = 0
    alerts = 0
    errors = 0
    now_iso = utc_now_iso()

    for link in links:
        link_id = link["id"]
        item_rel = link.get("items") or {}
        item_title = item_rel.get("title") if isinstance(item_rel, dict) else None
        search_query = (link.get("search_query") or item_title or "").strip()
        if not search_query or is_isbn_like(search_query):
            print(f"  skip {link_id}: missing non-ISBN search query")
            continue

        try:
            results = gramedia_search(search_query)
            best = pick_best_product(results, slug=link.get("gramedia_slug"), query=search_query)
            if not best or best.get("current_price") is None:
                print(f"  miss {link_id} ({search_query})")
                continue

            new_price = float(best["current_price"])
            old_price = float(link["current_price"]) if link.get("current_price") is not None else None
            original_price = float(best["original_price"]) if best.get("original_price") is not None else new_price
            target_price = float(link["target_price"]) if link.get("target_price") is not None else None

            client.update_wishlist_link(
                link_id,
                {
                    "current_price": new_price,
                    "original_price": original_price,
                    "discount_pct": best["discount_pct"],
                    "is_in_stock": best["in_stock"],
                    "gramedia_slug": best.get("slug") or link.get("gramedia_slug"),
                    "last_checked_at": now_iso,
                },
            )
            client.insert_price_history(
                {
                    "user_id": link["user_id"],
                    "wishlist_link_id": link_id,
                    "price": new_price,
                    "original_price": original_price,
                    "discount_pct": best["discount_pct"],
                    "is_in_stock": best["in_stock"],
                    "checked_at": now_iso,
                }
            )
            updated += 1

            should_alert = (
                bool(link.get("notify_enabled", True))
                and target_price is not None
                and new_price <= target_price
                and (old_price is None or new_price < old_price or old_price > target_price)
            )
            if should_alert:
                display_title = item_title or best["title"]
                client.insert_notification(
                    {
                        "user_id": link["user_id"],
                        "wishlist_link_id": link_id,
                        "title": f"Harga Turun: {display_title}",
                        "message": (
                            f"{display_title} sekarang {format_idr(new_price)} "
                            f"(target {format_idr(target_price)}, diskon {best['discount_pct']:.0f}%) di Gramedia."
                        ),
                        "old_price": old_price,
                        "new_price": new_price,
                        "is_read": False,
                    }
                )
                alerts += 1
                print(f"  ALERT {display_title}: {format_idr(new_price)} <= {format_idr(target_price)}")
            else:
                print(f"  ok {search_query}: {format_idr(new_price)}")
        except urllib.error.HTTPError as exc:
            errors += 1
            print(f"  HTTP ERROR {link_id}: {exc.code} {exc.reason}", file=sys.stderr)
        except Exception as exc:
            errors += 1
            print(f"  ERROR {link_id}: {exc}", file=sys.stderr)

    print(f"[worker] Done. updated={updated}, alerts={alerts}, errors={errors}.")
    return 1 if errors else 0


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="My-Lib Gramedia wishlist price checker (pure Python stdlib)."
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Fetch live Gramedia /ai/search, /ai/flash-sale, and /ai/promos without Supabase credentials.",
    )
    parser.add_argument(
        "--query",
        action="append",
        dest="queries",
        help="Title query to check in --dry-run mode (repeatable). Never pass an ISBN.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    if args.dry_run:
        return run_dry_run(args.queries or DEFAULT_DRY_RUN_QUERIES)
    return run_supabase_sync()


if __name__ == "__main__":
    raise SystemExit(main())

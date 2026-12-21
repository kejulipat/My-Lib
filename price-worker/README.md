# My-Lib Price Worker

Lightweight scheduled worker (pure **Python 3.14 stdlib**, zero external dependencies) that polls Gramedia.com's official read-only `/ai/*` JSON endpoints to track wishlist prices, record `price_history`, and trigger discount `notifications` in Supabase.

## Dry-Run Mode (No Supabase Required)

Fetches live data from `/ai/search?q=...`, `/ai/flash-sale`, and `/ai/promos`:

```powershell
python price-worker/price_check.py --dry-run
```

Custom title queries:

```powershell
python price-worker/price_check.py --dry-run --query "Atomic Habits" --query "Laut Bercerita"
```

> **Note:** Gramedia `/ai/search` does not return results for raw ISBN numbers (`978...`). Always pass a book title; the worker skips ISBN-like queries automatically.

## Supabase Sync Mode

Set environment variables for your **My-Lib** Supabase project:

```powershell
$env:SUPABASE_URL = "https://<your-project-ref>.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY = "<your-service-role-key>"
python price-worker/price_check.py
```

What it does:
1. Queries active `public.wishlist_links` where `store_name = 'gramedia'` and `deleted_at IS NULL`.
2. Searches Gramedia `/ai/search?q=<search_query or item.title>` (preferring exact `gramedia_slug` match).
3. Updates `current_price`, `original_price`, `discount_pct`, `is_in_stock`, and `last_checked_at`.
4. Appends a snapshot row to `public.price_history`.
5. Inserts a row into `public.notifications` when `notify_enabled = true` and `current_price <= target_price` (avoiding duplicate alerts when price hasn't dropped below the previous alert threshold).

## Scheduling Example (GitHub Actions / Task Scheduler)

Run every 6 hours via cron (`0 */6 * * *`) with `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` stored as secrets.

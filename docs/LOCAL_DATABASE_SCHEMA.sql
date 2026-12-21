-- My-Lib — Local SQLite Schema (for Flutter Drift / sqlite3)
-- Compatible with docs/DATABASE_SCHEMA.sql (Supabase PostgreSQL)
-- Uses client-generated UUIDs (TEXT) so offline Android & Windows inserts never collide.

PRAGMA foreign_keys = ON;

-- 1. Series
CREATE TABLE IF NOT EXISTS series (
  id TEXT PRIMARY KEY,
  user_id TEXT, -- nullable in Local-Only mode
  name TEXT NOT NULL,
  item_type TEXT NOT NULL DEFAULT 'comic'
    CHECK (item_type IN ('book_series', 'comic', 'manga', 'light_novel', 'magazine', 'other')),
  publisher TEXT,
  total_volumes_known INTEGER,
  cover_url TEXT,
  local_cover_path TEXT, -- cached/uploaded image path on device
  created_at TEXT NOT NULL, -- UTC ISO-8601
  updated_at TEXT NOT NULL,
  deleted_at TEXT, -- soft delete for two-way sync
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

-- 2. Items
CREATE TABLE IF NOT EXISTS items (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  series_id TEXT REFERENCES series(id) ON DELETE SET NULL,
  isbn_13 TEXT,
  isbn_10 TEXT,
  title TEXT NOT NULL,
  subtitle TEXT,
  authors TEXT,
  publisher TEXT,
  category TEXT NOT NULL DEFAULT 'book'
    CHECK (category IN ('book', 'comic', 'manga', 'light_novel', 'magazine', 'other')),
  genre TEXT,
  volume_number INTEGER,
  language TEXT DEFAULT 'id',
  page_count INTEGER,
  publish_year INTEGER,
  format TEXT,
  cover_url TEXT,
  local_cover_path TEXT,
  synopsis TEXT,
  metadata_source TEXT NOT NULL DEFAULT 'manual'
    CHECK (metadata_source IN ('google_books', 'open_library', 'anilist', 'jikan', 'gramedia', 'manual')),
  ownership_status TEXT NOT NULL DEFAULT 'owned'
    CHECK (ownership_status IN ('owned', 'wishlist', 'borrowed', 'lent', 'sold')),
  reading_status TEXT NOT NULL DEFAULT 'unread'
    CHECK (reading_status IN ('unread', 'reading', 'completed', 'on_hold', 'dropped')),
  current_page INTEGER NOT NULL DEFAULT 0,
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity >= 0),
  shelf_location TEXT,
  condition TEXT,
  purchase_price REAL,
  purchase_date TEXT,
  purchase_store TEXT,
  rating INTEGER CHECK (rating BETWEEN 1 AND 5),
  notes TEXT,
  started_at TEXT,
  finished_at TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

CREATE INDEX IF NOT EXISTS idx_local_items_isbn_13 ON items(isbn_13);
CREATE INDEX IF NOT EXISTS idx_local_items_series ON items(series_id, volume_number);
CREATE INDEX IF NOT EXISTS idx_local_items_status ON items(ownership_status, reading_status);
CREATE INDEX IF NOT EXISTS idx_local_items_sync ON items(sync_status, updated_at);

-- 3. Wishlist Store Links
CREATE TABLE IF NOT EXISTS wishlist_links (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  store_name TEXT NOT NULL DEFAULT 'gramedia'
    CHECK (store_name IN ('gramedia', 'tokopedia', 'shopee', 'periplus', 'other')),
  product_url TEXT NOT NULL,
  gramedia_slug TEXT,
  search_query TEXT,
  target_price REAL,
  current_price REAL,
  original_price REAL,
  discount_pct REAL DEFAULT 0,
  is_in_stock INTEGER NOT NULL DEFAULT 1, -- SQLite boolean (0/1)
  notify_enabled INTEGER NOT NULL DEFAULT 1,
  last_checked_at TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

CREATE INDEX IF NOT EXISTS idx_local_wishlist_item ON wishlist_links(item_id);
CREATE INDEX IF NOT EXISTS idx_local_wishlist_sync ON wishlist_links(sync_status, updated_at);

-- 4. Price History (append-only)
CREATE TABLE IF NOT EXISTS price_history (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  wishlist_link_id TEXT NOT NULL REFERENCES wishlist_links(id) ON DELETE CASCADE,
  price REAL NOT NULL,
  original_price REAL,
  discount_pct REAL DEFAULT 0,
  is_in_stock INTEGER NOT NULL DEFAULT 1,
  checked_at TEXT NOT NULL,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

CREATE INDEX IF NOT EXISTS idx_local_price_history_link ON price_history(wishlist_link_id, checked_at DESC);

-- 5. Notifications
CREATE TABLE IF NOT EXISTS notifications (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  wishlist_link_id TEXT REFERENCES wishlist_links(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  old_price REAL,
  new_price REAL,
  is_read INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

-- 6. Custom Tags / Shelves
CREATE TABLE IF NOT EXISTS tags (
  id TEXT PRIMARY KEY,
  user_id TEXT,
  name TEXT NOT NULL UNIQUE,
  color TEXT DEFAULT '#165B4C',
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error'))
);

CREATE TABLE IF NOT EXISTS item_tags (
  item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  updated_at TEXT NOT NULL,
  deleted_at TEXT,
  sync_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (sync_status IN ('pending', 'synced', 'error')),
  PRIMARY KEY (item_id, tag_id)
);

-- 7. Sync Metadata (stores last pull timestamp per table & user mode)
CREATE TABLE IF NOT EXISTS sync_state (
  table_name TEXT PRIMARY KEY,
  last_pulled_at TEXT,
  last_error TEXT
);

CREATE TABLE IF NOT EXISTS app_settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
-- Example keys: 'sync_mode' ('local_only' | 'supabase'), 'last_sync_at', 'device_id'

-- My-Lib — Initial PostgreSQL Schema for Supabase
-- Matches docs/DATABASE_SCHEMA.sql exactly, with verified RLS policies,
-- soft-delete deleted_at columns, updated_at triggers, and delta-sync indexes.

create extension if not exists "pgcrypto";

-- 1. Series (for comics, manga, light novels, and multi-volume book series)
create table public.series (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  item_type text not null default 'comic'
    check (item_type in ('book_series', 'comic', 'manga', 'light_novel', 'magazine', 'other')),
  publisher text,
  total_volumes_known integer,
  cover_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz -- soft delete for two-way sync with local SQLite
);

create index idx_series_user_id on public.series(user_id);
create index idx_series_updated_at on public.series(user_id, updated_at);

-- 2. Items (books, comics, manga, etc.)
create table public.items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  series_id uuid references public.series(id) on delete set null,
  isbn_13 text,
  isbn_10 text,
  title text not null,
  subtitle text,
  authors text,
  publisher text,
  category text not null default 'book'
    check (category in ('book', 'comic', 'manga', 'light_novel', 'magazine', 'other')),
  genre text,
  volume_number integer,
  language text default 'id',
  page_count integer,
  publish_year integer,
  format text, -- soft-cover, hard-cover, etc.
  cover_url text,
  synopsis text,
  metadata_source text not null default 'manual'
    check (metadata_source in ('google_books', 'open_library', 'anilist', 'jikan', 'gramedia', 'manual')),
  ownership_status text not null default 'owned'
    check (ownership_status in ('owned', 'wishlist', 'borrowed', 'lent', 'sold')),
  reading_status text not null default 'unread'
    check (reading_status in ('unread', 'reading', 'completed', 'on_hold', 'dropped')),
  current_page integer not null default 0,
  quantity integer not null default 1 check (quantity >= 0),
  shelf_location text,
  condition text,
  purchase_price numeric(12, 2),
  purchase_date date,
  purchase_store text,
  rating integer check (rating between 1 and 5),
  notes text,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index idx_items_user_id on public.items(user_id);
create index idx_items_isbn_13 on public.items(user_id, isbn_13);
create index idx_items_series on public.items(series_id, volume_number);
create index idx_items_status on public.items(user_id, ownership_status, reading_status);
create index idx_items_updated_at on public.items(user_id, updated_at);

-- 3. Wishlist Store Links (Gramedia / Tokopedia / Shopee / etc.)
create table public.wishlist_links (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id uuid not null references public.items(id) on delete cascade,
  store_name text not null default 'gramedia'
    check (store_name in ('gramedia', 'tokopedia', 'shopee', 'periplus', 'other')),
  product_url text not null,
  gramedia_slug text,
  search_query text,
  target_price numeric(12, 2),
  current_price numeric(12, 2),
  original_price numeric(12, 2),
  discount_pct numeric(5, 2) default 0,
  is_in_stock boolean default true,
  notify_enabled boolean not null default true,
  last_checked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index idx_wishlist_links_item on public.wishlist_links(item_id);
create index idx_wishlist_links_updated_at on public.wishlist_links(user_id, updated_at);

-- 4. Price History (append-only)
create table public.price_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  wishlist_link_id uuid not null references public.wishlist_links(id) on delete cascade,
  price numeric(12, 2) not null,
  original_price numeric(12, 2),
  discount_pct numeric(5, 2) default 0,
  is_in_stock boolean default true,
  checked_at timestamptz not null default now()
);

create index idx_price_history_link on public.price_history(wishlist_link_id, checked_at desc);

-- 5. Notifications (discount alerts)
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  wishlist_link_id uuid references public.wishlist_links(id) on delete set null,
  title text not null,
  message text not null,
  old_price numeric(12, 2),
  new_price numeric(12, 2),
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_notifications_user_id on public.notifications(user_id);
create index idx_notifications_updated_at on public.notifications(user_id, updated_at);

-- 6. Custom Tags / Shelves
create table public.tags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  color text default '#165B4C',
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id, name)
);

create index idx_tags_updated_at on public.tags(user_id, updated_at);

create table public.item_tags (
  item_id uuid not null references public.items(id) on delete cascade,
  tag_id uuid not null references public.tags(id) on delete cascade,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (item_id, tag_id)
);

create index idx_item_tags_updated_at on public.item_tags(updated_at);

-- Updated-at trigger
create or replace function public.handle_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_series_updated_at before update on public.series
  for each row execute function public.handle_updated_at();

create trigger set_items_updated_at before update on public.items
  for each row execute function public.handle_updated_at();

create trigger set_wishlist_links_updated_at before update on public.wishlist_links
  for each row execute function public.handle_updated_at();

create trigger set_notifications_updated_at before update on public.notifications
  for each row execute function public.handle_updated_at();

create trigger set_tags_updated_at before update on public.tags
  for each row execute function public.handle_updated_at();

create trigger set_item_tags_updated_at before update on public.item_tags
  for each row execute function public.handle_updated_at();

-- Row Level Security (RLS)
alter table public.series enable row level security;
alter table public.items enable row level security;
alter table public.wishlist_links enable row level security;
alter table public.price_history enable row level security;
alter table public.notifications enable row level security;
alter table public.tags enable row level security;
alter table public.item_tags enable row level security;

create policy "Users manage own series" on public.series
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own items" on public.items
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own wishlist links" on public.wishlist_links
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own price history" on public.price_history
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own notifications" on public.notifications
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own tags" on public.tags
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own item_tags" on public.item_tags
  for all using (
    exists (
      select 1 from public.items i
      where i.id = item_id and i.user_id = auth.uid()
    )
    and exists (
      select 1 from public.tags t
      where t.id = tag_id and t.user_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.items i
      where i.id = item_id and i.user_id = auth.uid()
    )
    and exists (
      select 1 from public.tags t
      where t.id = tag_id and t.user_id = auth.uid()
    )
  );

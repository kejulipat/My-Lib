# My-Lib

Aplikasi **native lintas platform (Windows & Android)** berbasis **Flutter** untuk tracking koleksi buku, komik, manga, light novel, dan bacaan lainnya — dengan **scan barcode ISBN di Android**, **sinkronisasi real-time (Supabase)**, **auto-fetch metadata & harga Gramedia JSON API resmi**, serta **pemantauan diskon wishlist**.

## Dokumen Proyek
- [Project Plan](docs/PROJECT_PLAN.md) — arsitektur, kebutuhan fungsional/non-fungsional, tech stack, dan roadmap 3 fase
- [Local Database Schema (SQLite / Drift)](docs/LOCAL_DATABASE_SCHEMA.sql) — skema lokal offline-first + antrean sync
- [Database Schema (Supabase PostgreSQL)](docs/DATABASE_SCHEMA.sql) — skema cloud + soft delete + Row Level Security (RLS)
- [Figma UI/UX Draft & Notes](docs/FIGMA.md) — ringkasan halaman & komponen
- **Figma Prototype:** https://www.figma.com/design/VAxYSvzMKeptXC9bul5AzH

## Tech Stack Utama
- **Frontend (100% Native Binary, tanpa Electron/WebView):** Flutter (Dart) — Android `.apk` & Windows `.exe`
- **Backend & Shared DB:** Supabase (PostgreSQL, Auth, Storage, Realtime, Edge Functions)
- **Offline Cache:** SQLite (`drift`)
- **Barcode Scanner (Android):** `mobile_scanner` (Google ML Kit)
- **API Metadata & Harga:**
  - Google Books API & Open Library API (ISBN → judul, penerbit, halaman, tahun)
  - AniList / Jikan API (komik, manga, light novel)
  - Gramedia.com Read-Only JSON API (`/ai/search`, `/ai/best-sellers`, `/ai/flash-sale`, `/ai/promos`)
- **UI/UX Prototype:** Figma

# My-Lib

Aplikasi **native lintas platform (Windows `.exe` & Android `.apk`)** berbasis **Flutter** untuk mencatat koleksi buku, komik, manga, light novel, dan bacaan lainnya — dengan pendekatan **local-first (SQLite)**, **sinkronisasi cloud opsional (Supabase)**, **scan barcode ISBN di Android**, **auto-fetch metadata & harga Gramedia `/ai/*` JSON API**, serta **pemantauan diskon wishlist**.

> **Status Proyek:** Implementasi awal selesai (`app/`, `supabase/`, `price-worker/`). Aplikasi Flutter dapat dijalankan dalam **Mode Local-Only** dengan data contoh Indonesia begitu tooling Flutter selesai dipasang (lihat [Setup Windows](docs/SETUP_WINDOWS.md)).

## Fitur Utama

- **Cover-First UI (Dark & Light Mode):** Tema *Shelf Dark* (`#0D1311`) dan *Warm Library Light* (`#F6F4EF`) dengan navigasi adaptif — Bottom Navigation Bar + FAB di Android (`<840px`) dan Sidebar `220px` di Windows (`≥840px`).
- **Manajemen Koleksi, Seri & Volume:** Pengelompokan seri otomatis (toggle *Seri ON/OFF*), peta matriks volume bolong, progres baca, rating, catatan, dan tampilan grid cover wall (`3×` / `6×`) atau tabel.
- **Dual Database (Offline-First):**
  - **SQLite lokal** selalu menjadi sumber data utama UI dan dapat berjalan tanpa akun/internet (*Mode Local-Only*).
  - **Supabase Sync (opsional):** sinkronisasi dua arah (`pending` push + delta pull `updated_at > last_pulled_at`, *Last-Write-Wins*, soft delete `deleted_at`) saat `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dikonfigurasi.
- **Auto-Lookup ISBN & Metadata:** Fallback chain **Google Books → Open Library → AniList GraphQL → Gramedia `/ai/search?q=<judul>`** (tidak pernah mencari Gramedia langsung dengan angka ISBN).
- **Scan Barcode ISBN (Android):** `mobile_scanner` (Google ML Kit) dengan mode *Single* & *Batch Scan*, serta fallback input/pencarian manual di Windows.
- **Wishlist, Promo & Price Tracker:** Banner promo & flash sale aktif dari Gramedia (`/ai/promos`, `/ai/flash-sale`), grafik riwayat harga (`fl_chart`), dan worker terjadwal untuk memantau target harga.
- **Statistik, Backup & Anti-Bloat:** Dashboard statistik baca & target tahunan, export CSV, database hanya menyimpan `cover_url` (tanpa blob gambar), cache sampul LRU berbatas (default 100 MB), dan kompresi/pembersihan database SQLite.

## Struktur Repositori

```text
My-Lib/
├── README.md
├── app/                                # Aplikasi Flutter native (Android & Windows)
│   ├── README.md                       # Panduan detail setup, build & struktur kode app
│   ├── pubspec.yaml
│   └── lib/
│       ├── core/                       # Config, SQLite DB, models, router, services, sync, theme
│       ├── shared/                     # Mock seed & widget adaptif bersama
│       └── features/                   # auth, home, library, series, book, add, scanner, wishlist, stats, settings
├── supabase/                           # Backend cloud opsional
│   ├── config.toml
│   ├── migrations/
│   │   └── 0001_initial_schema.sql     # Skema PostgreSQL + soft delete + RLS
│   └── functions/
│       ├── lookup-isbn/                # Edge Function fallback chain metadata + harga Gramedia
│       └── gramedia-promos/            # Edge Function normalisasi /ai/promos & /ai/flash-sale
├── price-worker/                       # Worker cek harga wishlist (Python stdlib, zero dependencies)
│   ├── README.md                       # Panduan dry-run, sync Supabase & penjadwalan
│   └── price_check.py
└── docs/                               # Dokumentasi perencanaan, skema DB & panduan setup
    ├── PROJECT_PLAN.md
    ├── SETUP_WINDOWS.md
    ├── LOCAL_DATABASE_SCHEMA.sql
    ├── DATABASE_SCHEMA.sql
    ├── FIGMA.md
    └── FUTURE_FEATURES.md
```

## Quick Start

> Sebelum menjalankan aplikasi Flutter di Windows, pastikan Flutter SDK, OpenJDK 17, Android SDK, dan Visual Studio Build Tools C++ sudah terpasang. Ikuti panduan lengkap di [docs/SETUP_WINDOWS.md](docs/SETUP_WINDOWS.md).

### 1. Menjalankan Aplikasi Flutter (`app/`)

```powershell
cd "d:\Projek\01 - Coding\My-Lib\app"

# Generate folder platform native (cukup sekali)
flutter create --platforms=android,windows --org com.mylib --project-name my_lib .

# Ambil dependency & verifikasi
flutter pub get
flutter analyze

# Jalankan Mode Local-Only (tanpa akun / Supabase)
flutter run -d windows
# atau
flutter run -d android
```

Untuk mengaktifkan sinkronisasi **Supabase**, tambahkan `--dart-define`:

```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

### 2. Menguji Price Worker (`price-worker/`)

Tidak memerlukan `pip install` (pure Python 3.14 stdlib):

```powershell
python price-worker/price_check.py --dry-run
```

Untuk mode sinkronisasi ke Supabase (lihat detail di [price-worker/README.md](price-worker/README.md)):

```powershell
$env:SUPABASE_URL = "https://YOUR_PROJECT.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY = "YOUR_SERVICE_ROLE_KEY"
python price-worker/price_check.py
```

### 3. Setup Backend Supabase (`supabase/`)

Buat project Supabase baru khusus **My-Lib**, lalu terapkan migrasi dan Edge Functions:

```powershell
npx supabase login
npx supabase link --project-ref YOUR_PROJECT_REF
npx supabase db push
npx supabase functions deploy lookup-isbn --no-verify-jwt
npx supabase functions deploy gramedia-promos --no-verify-jwt
```

## Dokumen Proyek

- [Project Plan](docs/PROJECT_PLAN.md) — arsitektur, kebutuhan fungsional/non-fungsional, strategi anti-bloat, dan roadmap 3 fase
- [Setup Windows](docs/SETUP_WINDOWS.md) — panduan instalasi tooling Flutter/Android/MSVC, Supabase, dan price worker di Windows
- [Local Database Schema (SQLite)](docs/LOCAL_DATABASE_SCHEMA.sql) — skema lokal offline-first + antrean `sync_status`
- [Database Schema (Supabase PostgreSQL)](docs/DATABASE_SCHEMA.sql) — skema cloud + soft delete + Row Level Security (RLS)
- [Figma UI/UX Draft & Notes](docs/FIGMA.md) — ringkasan 4 halaman (Design System, Android Dark, Windows Desktop, Android Light)
- [Future Features / Backlog](docs/FUTURE_FEATURES.md) — rencana fitur pasca-MVP (filter lanjutan, libraries terpisah, collections ala Steam, statistik lanjutan)
- [Flutter App README](app/README.md) — fitur aplikasi, build release `.apk` / `.exe`, dan peta folder `app/lib/`
- [Price Worker README](price-worker/README.md) — konfigurasi dry-run, sync Supabase, dan contoh cron
- **Figma Prototype:** https://www.figma.com/design/VAxYSvzMKeptXC9bul5AzH

## Tech Stack Utama

| Komponen | Teknologi | Keterangan |
| :--- | :--- | :--- |
| Frontend Native | **Flutter (Dart)** | Android `.apk` & Windows `.exe` tanpa Electron/WebView |
| State & Routing | `flutter_riverpod`, `go_router` | State reaktif & navigasi adaptif |
| Local Database | `sqlite3` (`sqlite3_flutter_libs`) | Offline-first tanpa codegen (`drift` tersedia untuk migrasi opsional) |
| Cloud & Sync | **Supabase** (`supabase_flutter`) | PostgreSQL, Auth, Storage, Realtime, Edge Functions |
| Barcode Scanner | `mobile_scanner` | Google ML Kit (Android) |
| Visual & Media | `fl_chart`, `cached_network_image`, `flutter_cache_manager` | Grafik statistik/harga & cache sampul berbatas |
| Export Backup | `csv` | Export koleksi lokal ke CSV |
| API Metadata & Harga | Google Books, Open Library, AniList GraphQL, Gramedia `/ai/*` | Lookup hybrid ISBN → judul → harga/promo Indonesia |
| Price Worker | **Python 3.14 (stdlib)** | Zero external dependencies |
| UI/UX Prototype | **Figma** | 4 halaman & token warna Dark/Light |

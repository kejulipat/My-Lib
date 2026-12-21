# My-Lib — Flutter Native App (Android & Windows)

Aplikasi **100% Native** lintas platform (**Android `.apk` & Windows `.exe`**) untuk mencatat koleksi buku, komik, manga, light novel, seri & volume bolong, serta wishlist dengan harga **Gramedia `/ai/*` JSON API**.

## Fitur Utama
- **Cover-First UI** (selaras dengan draft Figma):
  - **Shelf Dark** (`#0D1311` / `#16201D` / `#2FA88B` / `#EC6E45`)
  - **Warm Library Light** (`#F6F4EF` / `#FFFFFF` / `#165B4C` / `#D95F3B`)
  - Navigasi adaptif: Bottom Navigation Bar + FAB di Android (`<840px`) dan Sidebar 220px di Windows (`>=840px`).
- **Dual Database (Offline-First)**:
  - **SQLite Lokal** (`sqlite3` + skema 1:1 dengan `docs/LOCAL_DATABASE_SCHEMA.sql`) selalu aktif sebagai sumber data utama UI.
  - **Supabase Sync (opsional)**: sinkronisasi dua arah (`pending` push + delta pull `updated_at > last_pulled_at`, Last-Write-Wins, soft delete `deleted_at`).
  - Saat `SUPABASE_URL` / `SUPABASE_ANON_KEY` tidak diberikan, aplikasi berjalan mulus dalam **Mode Local-Only** dengan data contoh Indonesia (Atomic Habits, Naruto, One Piece, Bumi, Jujutsu Kaisen, Solo Leveling, Doraemon, Laut Bercerita, Filosofi Teras).
- **Auto-Lookup ISBN & Metadata**:
  - Fallback chain: **Google Books → Open Library → AniList GraphQL → Gramedia `/ai/search?q=<judul>`** (tidak pernah mencari Gramedia langsung dengan angka ISBN).
  - Live promo & flash sale dari `/ai/promos` dan `/ai/flash-sale`.
- **Anti-Bloat Cover Cache**: `CoverCacheManager` dengan batas ukuran cache (default 100 MB) + tombol bersihkan cache di Pengaturan.
- **Scan Barcode ISBN**: `mobile_scanner` di Android (Single & Batch Mode) dengan fallback input/pencarian manual yang rapi di Windows Desktop.
- **Export CSV**: Backup koleksi lokal langsung ke format CSV.

## Cara Setup & Menjalankan

Folder platform native (`android/`, `windows/`) dapat di-generate di mesin dev setelah Flutter SDK terpasang (lihat `../docs/SETUP_WINDOWS.md`).

```powershell
cd "d:\Projek\01 - Coding\My-Lib\app"

# 1. Generate folder platform native (hanya sekali, aman dijalankan pada folder app/)
flutter create --platforms=android,windows --org com.mylib --project-name my_lib .

# 2. Ambil seluruh package
flutter pub get

# 3. Verifikasi analisis statis
flutter analyze
```

### Menjalankan dalam Mode Local-Only (Tanpa Akun / Supabase)
```powershell
# Windows Desktop
flutter run -d windows

# Android Device / Emulator
flutter run -d android
```

### Menjalankan dengan Supabase Cloud Sync
```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

### Build Release
```powershell
# Android APK
flutter build apk --release `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY

# Windows EXE
flutter build windows --release `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

## Struktur Kode
```text
lib/
├── main.dart                    # Inisialisasi SQLite, Supabase opsional, seed awal
├── app.dart                     # MaterialApp.router + tema Dark/Light/Sistem
├── core/
│   ├── config/app_config.dart   # Konfigurasi --dart-define
│   ├── db/local_database.dart   # Skema SQLite 1:1 + CRUD + grouping seri
│   ├── models/models.dart       # Model & enum sesuai CHECK constraints SQL
│   ├── providers/app_providers.dart
│   ├── router/app_router.dart   # Route GoRouter (/login, /, /library, /series/:id, ...)
│   ├── services/book_lookup_service.dart
│   ├── sync/sync_service.dart   # Two-way push/pull Last-Write-Wins
│   └── theme/app_theme.dart     # Token Figma Shelf Dark & Warm Library Light
├── shared/
│   ├── mock_seed.dart           # Seed koleksi Indonesia untuk first-run
│   └── widgets/                 # AdaptiveShell, CoverPosterCard, CoverArt, chips
└── features/
    ├── auth/                    # Login & Lanjut Mode Local-Only
    ├── home/                    # Hero Spotlight + Poster Rails
    ├── library/                 # Cover Wall 3x/6x + Seri ON/OFF + Table view
    ├── series/                  # Dual progress bar + Peta Volume Matrix
    ├── book/                    # Header gradien atmosferik + kontrol baca + harga
    ├── add/                     # Cari Judul/ISBN vs Isi Manual
    ├── scanner/                 # mobile_scanner Android + fallback Windows
    ├── wishlist/                # Banner promo Gramedia + riwayat harga fl_chart
    ├── stats/                   # Target baca 2026 + bar chart + top penerbit
    └── settings/                # Dual DB switch, Sync, Tema, Cache, Export CSV
```

## Catatan Penting
- File ini sengaja **tidak** menggunakan code generation (`.g.dart` / `build_runner`) untuk SQLite agar tidak pernah gagal compile akibat file part yang hilang. Dependency `drift` tetap dicantumkan pada `pubspec.yaml` apabila ingin bermigrasi ke query Drift ber-tipe di iterasi berikutnya.
- Untuk font `Plus Jakarta Sans` dan `Merriweather`, Anda dapat menambahkan file `.ttf` ke `assets/fonts/` dan mendaftarkannya di `pubspec.yaml`; tanpa file font, aplikasi otomatis menggunakan fallback font sistem yang bersih.

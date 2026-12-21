# Project Plan — My-Lib (Windows & Android)

Aplikasi **100% Native** lintas platform (**Windows `.exe` & Android `.apk`**) menggunakan **Flutter** untuk mencatat koleksi buku, komik, manga, light novel, dan bacaan lainnya — lengkap dengan **scan barcode ISBN di Android**, **sinkronisasi database real-time (Supabase)**, **auto-fetch metadata & harga Gramedia JSON resmi**, serta **wishlist & alert diskon**.

> **Status Proyek:** Tahap Planning & UI/UX Draft di Figma  
> **Tech Stack Terpilih:** Flutter (Dart) + Supabase (PostgreSQL, Auth, Storage, Realtime, Edge Functions) + Figma (Prototype & UI/UX)  
> **Repositori:** `https://github.com/kejulipat/My-Lib.git`

---

## 1. Functional Requirements

### A. Manajemen Koleksi & Tracking Bacaan (Windows + Android)
- Kategori item: `Buku`, `Komik / Manga`, `Light Novel`, `Majalah`, `Lainnya`.
- Dukungan **Seri & Volume (Hybrid Grouping)**:
  - Di **database (`items` + `series`)**, setiap volume tetap disimpan **1 baris per volume** (agar scan barcode, status baca per jilid, rak, harga beli, dan pencarian *"Naruto 42"* tetap akurat).
  - Di **Beranda / Koleksi (default)**, komik/manga/light novel/buku fantasi berseri **dikelompokkan jadi 1 Kartu Seri** (contoh: *Naruto* `58/72 vol`, *One Piece* `101/104 vol`) dengan progress bar kepemilikan + progres baca. Saat diketuk, masuk ke halaman **Detail Seri** berisi peta nomor volume (hijau = selesai, emerald muda = dimiliki belum dibaca, putus-putus = bolong / `+ Wishlist`).
  - Saat user mengetik di **Search bar**, hasil otomatis kembali menampilkan level **per volume**. Tersedia juga toggle `Kelompokkan Seri`.
- Status kepemilikan: `Dimiliki (Owned)`, `Wishlist`, `Dipinjam`, `Dipinjamkan`, `Dijual`.
- Status baca: `Belum Dibaca`, `Sedang Dibaca`, `Selesai`, `Ditunda (On Hold)`, `Drop`.
- Progress baca: halaman (`current_page` / `total_pages`) atau chapter/volume, tanggal mulai & selesai, rating (1–5), catatan/ulasan.
- Info fisik opsional: lokasi rak/lemari, kondisi buku, tanggal & harga beli, toko pembelian.
- Pencarian cepat, filter multi-kriteria (jenis, penerbit, genre, status baca, status punya, rak), dan sortir.
- Dashboard statistik:
  - Total buku/komik yang dimiliki & rincian per kategori/penerbit.
  - Jumlah & persentase yang sudah dibaca vs belum dibaca (TBR).
  - Total nilai koleksi (berdasarkan harga beli).
  - Progress target baca tahunan/bulanan.

### B. Scan Barcode ISBN (Android)
- Scan **EAN-13 / ISBN-13 / ISBN-10** lewat kamera Android (`mobile_scanner` / Google ML Kit).
- Mode **single scan** (scan → preview hasil auto-fetch → simpan) dan **batch scan** (scan banyak buku berturut-turut untuk input rak).
- Cek duplikat otomatis berdasarkan ISBN sebelum menyimpan (dengan opsi tambah `quantity`).
- Fallback input ISBN manual atau pencarian judul jika barcode rusak/buku tanpa ISBN.

### C. Auto-Fetch Metadata & Integrasi Toko
- **Google Books API** (sumber metadata ISBN #1: judul, penulis, penerbit, halaman, tahun, sinopsis).
- **Open Library API** (fallback metadata ISBN #2 + cover alternatif).
- **AniList / Jikan (MAL) API** (khusus komik/manga/light novel: genre, sinopsis, jumlah volume, cover HD).
- **Gramedia.com AI Search JSON API (Terverifikasi Resmi via `llms.txt` → `/ai`)**:
  - `GET https://www.gramedia.com/ai/search?q=<judul>` → harga IDR, harga coret, persentase diskon, stok, format, link produk, cover edisi Indonesia.
  - `GET https://www.gramedia.com/ai/best-sellers?type=book` → buku terlaris.
  - `GET https://www.gramedia.com/ai/flash-sale` → status & produk flash sale aktif.
  - `GET https://www.gramedia.com/ai/promos` → banner & periode promo aktif.
  - *Catatan penting hasil verifikasi:* endpoint `/ai/search` **tidak** mendukung pencarian angka ISBN (`q=978...` → kosong) dan tidak selalu mengembalikan `publisher`/`page_count`. Oleh karena itu dipakai alur hybrid: **ISBN → Google Books/Open Library/AniList (dapat judul & penerbit) → judul dikirim ke Gramedia `/ai/search` (dapat harga, diskon, stok & cover Indo).**
- **Tokopedia & Shopee**: tidak menyediakan public search/discount API gratis (API resmi khusus seller/mitra affiliate). Untuk MVP: simpan URL produk + target harga + tombol deep-link pencarian; otomasi lanjutan di Fase 3 via affiliate/agregator resmi.
- User tetap bisa mengedit seluruh metadata & mengunggah cover sendiri ke Supabase Storage.

### C2. Strategi Penyimpanan Sampul Buku (Anti-Bloat)
- **Prioritas sumber `cover_url` otomatis:** (1) **Gramedia CDN** (`cdn.gramedia.com/...` — akurat untuk edisi Indonesia), (2) **Google Books / Open Library Covers API**, (3) **AniList / Jikan** (untuk manga/light novel).
- **Database tidak menyimpan blob gambar:** SQLite & PostgreSQL hanya menyimpan string `cover_url` (~80 byte).
- **Thumbnail Disk Cache berbatas (LRU):** `cached_network_image` + auto-resize ke thumbnail ~300px (WebP/JPEG ~15–30 KB/buku → **1.000 buku ≈ 15–30 MB**), lengkap dengan batas cache (50/100 MB) dan tombol **"Bersihkan Cache Sampul"** di Pengaturan.
- **Cover Foto Manual:** hanya di-resize (maks `600×900px`, WebP/JPEG q=75 ≈ 40–80 KB) lalu di-upload ke Supabase Storage privat.

### D. Wishlist & Notifikasi Diskon
- Simpan item wishlist + tautan toko (Gramedia, Tokopedia, Shopee, dll.) + **target harga**.
- Tampilkan harga saat ini, harga normal/coret, `%` diskon, status stok, dan grafik riwayat harga (`price_history`).
- Banner flash sale & promo Gramedia aktif dari `/ai/flash-sale` dan `/ai/promos`.
- Notifikasi saat harga turun di bawah target (push notification FCM di Android + notifikasi desktop di Windows).

---

## 2. Non-Functional Requirements
- **100% Native Compiled Binary**: Flutter compile ke ARM64 `.apk` (Android) dan x64 `.exe` (Windows) — tanpa Electron, tanpa WebView, tanpa web app.
- **Tampilan Adaptif per OS**: Material 3 pada Android, tata letak sidebar desktop lebar & shortcut keyboard (opsi `fluent_ui` / adaptive Material 3) pada Windows.
- **Offline-First**: SQLite lokal (`drift`) untuk akses & update koleksi saat offline; sinkronisasi otomatis ke Supabase saat online.
- **Keamanan & Privasi**: Supabase Auth + Row Level Security (RLS) per user, tidak menyimpan cookie/kredensial akun marketplace user.

---

## 3. Arsitektur Sistem

```mermaid
flowchart LR
    subgraph Clients["Aplikasi Native (Flutter)"]
        AND["Android (.apk) — Material 3 + ML Kit Barcode"]
        WIN["Windows (.exe) — Desktop Layout + Shortcut"]
    end

    subgraph Local["Cache Lokal (Offline-First)"]
        SQL["SQLite (Drift)"]
    end

    subgraph Backend["Backend (Supabase)"]
        AUTH["Auth"]
        DB["PostgreSQL + Realtime"]
        STR["Storage (Cover Custom)"]
        EF["Edge Functions (lookup-isbn & notifier)"]
    end

    subgraph External["Sumber Data Publik"]
        GB["Google Books API"]
        OL["Open Library API"]
        AL["AniList / Jikan API"]
        GR["Gramedia.com /ai/* JSON API"]
    end

    subgraph Worker["Price Tracker Worker (Fase 3)"]
        PW["Scheduled Worker (Node/Python)"]
        MP["Store Links / Affiliate API"]
    end

    AND <--> SQL
    WIN <--> SQL
    AND <--> AUTH
    WIN <--> AUTH
    AND <--> DB
    WIN <--> DB
    AND <--> STR
    WIN <--> STR
    AND --> EF
    WIN --> EF
    EF --> GB
    EF --> OL
    EF --> AL
    EF --> GR
    PW --> GR
    PW --> MP
    PW --> DB
```

---

## 4. Tech Stack & Paket Utama

| Layer | Teknologi | Keterangan |
| :--- | :--- | :--- |
| Frontend (Windows + Android) | **Flutter (Dart)** | 1 codebase, compiled native `.exe` & `.apk` |
| State Management | `flutter_riverpod` | Reaktif, testable, cocok dengan async stream Supabase |
| Navigation | `go_router` | Deep-link & routing adaptif mobile/desktop |
| Barcode Scanner (Android) | `mobile_scanner` | Google ML Kit, cepat & offline |
| Offline Local DB | `drift` (`sqlite3_flutter_libs`) | Offline-first cache + query cepat |
| Backend & Sync | `supabase_flutter` | Auth, PostgreSQL, Realtime, Storage, Edge Functions |
| Charts | `fl_chart` | Statistik baca & grafik riwayat harga wishlist |
| Notifications | `firebase_messaging` + `flutter_local_notifications` | Push alert Android & toast Windows |
| Export/Backup | `csv` / `excel` | Backup koleksi lokal |
| UI/UX & Prototype | **Figma** | Design System, Android Screens, Windows Screens |
| Price Worker (Fase 3) | **Python / Node.js** (cron / GitHub Actions) | Polling Gramedia `/ai/*` & sumber affiliate |

---

## 5. Arsitektur Dual Database (Local SQLite + Supabase Sync)

Aplikasi mendukung **2 database yang bekerja berdampingan** menggunakan pola **Repository + Sync Engine** (*local-first*):

1. **Database Lokal (`Drift` / SQLite)** — [`docs/LOCAL_DATABASE_SCHEMA.sql`](LOCAL_DATABASE_SCHEMA.sql)
   - Selalu dipakai sebagai sumber data utama UI (super cepat, 0 latensi jaringan, tetap jalan 100% offline).
   - Bisa berjalan dalam mode **Local-Only** tanpa wajib login/internet.
2. **Database Cloud (`Supabase` / PostgreSQL)** — [`docs/DATABASE_SCHEMA.sql`](DATABASE_SCHEMA.sql)
   - Digunakan saat mode **Supabase Sync** aktif (login akun) untuk sinkronisasi otomatis **Android ↔ Windows** + backup cloud + `Realtime`.

### Mekanisme Sinkronisasi Dua Arah
- **Client-generated UUID** di semua tabel agar data yang dibuat offline di HP & Windows tidak pernah bentrok ID.
- **Soft delete (`deleted_at`)** sehingga penghapusan di satu perangkat ikut terhapus di perangkat lain.
- **Kolom `sync_status` (`pending` / `synced` / `error`)** + tabel `sync_state` (`last_pulled_at`) hanya ada di SQLite lokal untuk antrean push & pull delta.
- **Push:** kirim baris dengan `sync_status = 'pending'` ke Supabase (`upsert` by `id`).
- **Pull:** tarik baris di Supabase dengan `updated_at > last_pulled_at` dan gabungkan ke SQLite menggunakan aturan **Last-Write-Wins** (`updated_at` terbaru menang).
- **Mode Switch:** User dapat berpindah dari *Local-Only* → *Supabase Sync* kapan saja di menu Pengaturan (seluruh data lokal otomatis diberi `user_id` lalu di-push ke cloud).

Tabel inti (identik di lokal & cloud):
- `series` — pengelompokan seri komik/manga/light novel/novel seri
- `items` — metadata buku/komik + status kepemilikan + progres baca + info pembelian
- `wishlist_links` — URL produk per toko (`gramedia`, `tokopedia`, `shopee`, `other`), harga saat ini, diskon, target harga
- `price_history` — riwayat harga *(append-only)* untuk grafik & deteksi diskon asli
- `notifications` — riwayat alert harga turun / di bawah target
- `tags` & `item_tags` — label/rak kustom

---

## 6. Struktur Folder Repositori

```text
My-Lib/
├── docs/
│   ├── PROJECT_PLAN.md          # Dokumen rencana proyek ini
│   ├── LOCAL_DATABASE_SCHEMA.sql # Draft skema SQLite lokal (Drift) + sync_status
│   ├── DATABASE_SCHEMA.sql      # Draft skema PostgreSQL + RLS Supabase
│   └── FIGMA.md                 # Link & ringkasan draft Figma
├── app/                      # (Fase 1) Flutter project (Android + Windows)
│   ├── lib/
│   │   ├── core/             # Theme, tokens, router, Supabase, Drift DB
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── dashboard/    # Statistik dimiliki vs dibaca
│   │   │   ├── library/      # Koleksi, detail, seri/volume
│   │   │   ├── scanner/      # Barcode ISBN scanner (Android)
│   │   │   ├── wishlist/     # Wishlist, promo Gramedia, riwayat harga
│   │   │   └── settings/     # Sync, export/import CSV, notifikasi
│   │   └── main.dart
│   ├── android/
│   └── windows/
├── supabase/                 # (Fase 1) Migrations & Edge Functions
│   ├── migrations/
│   └── functions/
│       └── lookup-isbn/      # Chain: Google Books -> Open Library -> AniList -> Gramedia /ai/search
└── price-worker/             # (Fase 3) Worker terjadwal cek harga wishlist
```

---

## 7. Kebutuhan Tooling di PC Windows

| Tool | Status | Fungsi |
| :--- | :--- | :--- |
| `git`, `node`, `npm`, `python` 3.14 | ✅ Terinstall | Repo, Supabase CLI, script worker |
| **Flutter SDK + Dart** | ⬜ Perlu install | Build app Windows & Android |
| **Android Studio / SDK + JDK 17** | ⬜ Perlu install | Build `.apk` Android & emulator |
| **Visual Studio Build Tools (C++ Desktop)** | ⬜ Perlu install | Build `.exe` Flutter Windows |
| **Docker Desktop** | ⚪ Opsional | Hanya jika self-host Supabase lokal |

---

## 8. Roadmap Implementasi

### Fase 0 — Planning & Prototype (Sedang Berjalan)
- [x] Finalisasi tech stack (Flutter native + Supabase + Gramedia `/ai/*` JSON API)
- [x] Draft project plan & skema database
- [ ] Draft UI/UX di Figma (Design System, Android 5 layar, Windows 3 layar)
- [ ] Review & iterasi prototype di Figma

### Fase 1 — MVP Inti (Koleksi & Barcode Sync)
- [ ] Install Flutter SDK, Android SDK/JDK 17, VS C++ Build Tools
- [ ] Setup project Supabase + jalankan migration `DATABASE_SCHEMA.sql` + Edge Function `lookup-isbn`
- [ ] Setup project Flutter di `app/` (Android + Windows)
- [ ] Auth, CRUD buku/komik, seri & volume, filter/search
- [ ] Dashboard statistik (dimiliki vs dibaca, target baca)
- [ ] Barcode Scanner Android (`mobile_scanner`) + auto-fetch Google Books/Open Library/AniList + harga Gramedia
- [ ] Verifikasi sinkronisasi real-time Android ↔ Windows

### Fase 2 — Produktivitas & Offline Support
- [ ] Cache lokal SQLite (`drift`) + sinkronisasi offline
- [ ] Mode **Batch Scan** di Android
- [ ] Pelacak volume bolong untuk seri komik/manga
- [ ] Export / Import CSV & backup
- [ ] Dark mode & polish desktop Windows (shortcut keyboard, tabel/grid)

### Fase 3 — Wishlist & Diskon Otomatis
- [ ] Halaman Wishlist + tab Promo & Flash Sale Gramedia (`/ai/flash-sale`, `/ai/promos`)
- [ ] Price Checker Worker terjadwal → update `wishlist_links` & `price_history`
- [ ] Grafik riwayat harga (`fl_chart`)
- [ ] Push notification Android (FCM) + notifikasi desktop Windows

---

## 9. Catatan Fitur Masa Depan (Post-MVP Backlog)

Rincian lengkap tersimpan di [`docs/FUTURE_FEATURES.md`](FUTURE_FEATURES.md):
- **Filter lanjutan buku** (multi-filter penulis, penerbit, genre, bahasa, tahun, format, rak, rating, preset filter)
- **Libraries per jenis buku** (`Comic`, `Textbook`, `Buku`, dll. dengan tampilan & field spesifik)
- **Collection ala Steam** (manual & dynamic/smart collections, 1 buku multi-koleksi, mosaic cover)
- **Reading Statistics, History & Rating lanjutan** (log sesi baca, heatmap/streak, distribusi rating, *Year-in-Review*)

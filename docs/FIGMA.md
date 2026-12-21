# My-Lib — Figma UI/UX Draft & Prototype

- **File Figma:** https://www.figma.com/design/VAxYSvzMKeptXC9bul5AzH
- **Bahasa Desain (Mobile & Desktop):** *Cover-First* terinspirasi dari **game launcher (PlayStation/Steam/Playnite)**, **video streaming (Netflix/Apple TV)**, dan **comic reader (Mihon/WEBTOON)** — fokus pada sampul, *Hero Spotlight*, *poster rails*, dan *grouped series*.
- **Tema Lengkap:** Mendukung **Dark Mode (`Shelf Dark`: `#0D1311`)** dan **Light Mode (`Warm Library`: `#F6F4EF`)**.

## Struktur Halaman (4 Halaman)

### 1. `01 — Design System`
- **Figma Variables (`My-Lib Tokens`):** 15 token warna semantik.
- **Tipografi:** `Plus Jakarta Sans` + `Merriweather` (judul cover).
- **Reusable Components:** `Stat Card`, `Status Chip`, `Discount Badge`, `Wishlist Deal Card`.

### 2. `02 — Android Dark Mode (390×844)`
1. **01 — Android Beranda (Cover-First):** App bar ringkas (`142 punya • 84 dibaca`), filter chip horizontal, **Hero Spotlight Card** (*Atomic Habits* + `+10 Hal` & `Detail`), **Rail `Seri Komik & Fantasi`** (cover bertumpuk *Naruto `58/72`*, *One Piece `101/104`*, *Bumi `8/15`*, *Solo Leveling `6/14`*), dan **Rail `Lagi Diskon di Wishlist`**.
2. **02 — Android Pustaka (Cover Wall 3×):** Grid 3 kolom padat dengan corner badge (`14 blg`, `3 blg`, `8/15`, `55%`, `20/24`, `100%`, `TBR`), progress bar tepi bawah, dan toggle `Seri: ON • 3×`.
3. **03 — Android Scan Barcode:** Viewfinder kamera ISBN-13 / EAN-13, `Single Scan` / `Batch Mode`, bottom sheet hasil **Google Books + Gramedia `/ai/search`**.
4. **04 — Android Detail Buku:** Header gradien atmosferik dari warna cover, rating, strip metadata, progres baca, catatan, dan cek harga toko.
5. **05 — Android Wishlist & Diskon:** Banner promo aktif `gramedia.com/ai/promos` + grid poster 2×2.
6. **06 — Android Detail Seri (Naruto):** Header gradien terracotta, dual progress bar (*Kepemilikan* & *Sudah Dibaca*), filter `Semua / Punya / Bolong`, peta matriks volume (`1–18`), dan aksi cepat volume.
7. **07 — Android Tambah Manual:** Toggle `Cari Judul / ISBN` vs `Isi Manual`, tombol pintas `Scan ISBN`, upload/tempel URL sampul (dengan keterangan kompresi otomatis anti-bloat), field Judul, Penulis, Jenis, Seri & Volume, Penerbit, Halaman, ISBN opsional, Harga Beli, status kepemilikan/baca, dan CTA sticky *Simpan ke Pustaka (Lokal & Sync)*.
8. **08 — Android Pengaturan:** Database & Sinkronisasi (`Local SQLite + Supabase Sync`, tombol `Sync`, toggle `Local-Only`), Tema (`Gelap / Terang / Sistem`), `Kelompokkan Seri`, kolom grid pustaka, Cache Sampul anti-bloat (`24,8 / 100 MB` + tombol `Hapus`), cek diskon Gramedia otomatis, alert harga target, dan Export/Import data.
9. **09 — Android Statistik Baca** (`17:3`): Ringkasan *Total Buku vs Komik* dimiliki & dibaca, progres **Target Baca 2026** (`84/100`), grafik baca bulanan, daftar penerbit teratas (*Elex Media*, *GPU*, *KPG*), dan estimasi nilai koleksi.
10. **10 — Android Login & Sync** (`16:398`): Tema *Shelf Dark* (`#0D1311`) dengan opsi masuk Email/Password, tombol masuk Google, dan tombol **Lanjut Mode Local-Only (Tanpa Akun)**.

### 3. `03 — Windows Desktop (1440×900)` — Cover-First (Selaras Android)
1. **01 — Windows Beranda (Cover-First):** Sidebar ringkas (`142 punya • 84 dibaca` + `Synced • Scan HP`), **Wide Hero Spotlight Banner** (*Atomic Habits* + teaser promo Gramedia), shelf **6 cover seri bertumpuk** (*Naruto*, *One Piece*, *Bumi*, *Jujutsu Kaisen*, *Solo Leveling*, *Doraemon*), dan strip diskon wishlist.
2. **02 — Windows Pustaka (Cover Wall 6×):** Toolbar filter + toggle `Seri: ON` + switcher `Grid Cover / Tabel`, wall **12 sampul** dengan corner badge & bottom progress bar.
3. **03 — Windows Wishlist & Harga:** Banner promo Gramedia + split view grid poster 2×2 di kiri dan perbandingan harga toko + grafik riwayat harga 6 bulan di kanan.
4. **04 — Windows Pengaturan:** Layout 2 kolom — Database & Sinkronisasi (Dual DB SQLite lokal + Supabase, antrean pending, buka folder SQLite), Tampilan & Pustaka (tema + grouping seri + kolom grid), Penyimpanan & Cache Sampul (`24,8 / 100 MB` LRU + `Bersihkan`), serta Integrasi API Gramedia & Export/Import CSV/JSON.
5. **05 — Windows Statistik Baca** (`16:237`): Layout desktop *Shelf Dark* dengan sidebar `220px`, ringkasan *Total Buku vs Komik* dimiliki & dibaca, **Target Baca 2026** (`84/100`), grafik baca bulanan, penerbit teratas (*Elex Media*, *GPU*, *KPG*), dan estimasi nilai koleksi.
6. **06 — Windows Login & Sync** (`16:362`): Layout split hero + form dalam tema *Shelf Dark* (`#0D1311`) dengan opsi Email/Password, tombol masuk Google, dan tombol **Lanjut Mode Local-Only (Tanpa Akun)**.

### 4. `04 — Android Light Mode (390×844)` — Warm Library Cover-First
1. **01 — Android Light Beranda** (Hero Emerald kontras di atas kanvas krem hangat `#F6F4EF` + drop shadow lembut pada cover)
2. **02 — Android Light Pustaka** (Cover Wall 3×)
3. **03 — Android Light Detail Buku** (Header gradien tinted teal lembut)
4. **04 — Android Light Wishlist** (Banner terracotta + grid poster 2×2)
5. **05 — Android Light Detail Seri** (Header gradien peach lembut + matriks volume emerald/dashed terracotta)
6. **06 — Android Light Tambah Manual** (Form tambah buku/komik manual + pintas Scan ISBN + sampul opsional)
7. **07 — Android Light Pengaturan** (Dual DB Sync, tema, cache sampul anti-bloat, promo Gramedia, backup)
8. **08 — Android Light Statistik Baca** (`17:109`) (Warm Library `#F6F4EF`: Total Buku vs Komik, Target Baca 2026 `84/100`, grafik baca bulanan, top penerbit, estimasi nilai koleksi)
9. **09 — Android Light Login & Sync** (`16:432`) (Warm Library `#F6F4EF`: Email/Password, Google sign-in, dan *Lanjut Mode Local-Only (Tanpa Akun)*)

# My-Lib — Catatan Fitur Masa Depan (Backlog / Post-MVP)

Daftar ide & peningkatan lanjutan setelah MVP Fase 1 selesai.

---

## 1. Filter Lanjutan Buku & Komik
- Multi-filter yang bisa digabung:
  - Kategori / jenis bacaan (`Buku`, `Komik / Manga`, `Light Novel`, `Textbook`, `Majalah`)
  - Penulis / pengarang / ilustrator
  - Penerbit & tahun terbit
  - Genre / tag & bahasa
  - Format (`Soft Cover`, `Hard Cover`, dll.)
  - Status kepemilikan (`Dimiliki`, `Wishlist`, `Dipinjam`, `Dipinjamkan`) & status baca
  - Lokasi rak fisik, rentang harga beli, dan rating bintang
- Sortir fleksibel (terbaru ditambahkan, judul A–Z, progres baca, rating tertinggi, harga, jumlah volume bolong).
- Simpan kombinasi filter sebagai preset cepat (*saved filters*).

---

## 2. Libraries Terpisah per Jenis Buku
Memisahkan tampilan pustaka menjadi **Library khusus tiap tipe** (mirip kategori library di launcher):
- **Comic / Manga Library** — fokus *grouped series*, peta kelengkapan volume bolong, dan status per jilid.
- **Textbook Library** — fokus metadata akademik (edisi, mata kuliah/topik, semester, tahun terbit, ISBN, catatan belajar).
- **Buku (Fiksi / Non-Fiksi) Library** — fokus progres halaman, target baca, catatan/kutipan, dan rating.
- Pengaturan default tampilan (jumlah kolom, grouping, field yang ditampilkan) bisa berbeda di setiap library.

---

## 3. Fitur Collection (Ala Steam Collections)
Mengelompokkan buku/komik secara bebas seperti **Collections di Steam**:
- **Manual Collections:** satu buku bisa masuk ke beberapa koleksi sekaligus (contoh: *Favorit 2026*, *Rekomendasi Teman*, *Bacaan Liburan*, *Kuliah Semester 5*, *Belum Dibuka dari Plastik*).
- **Dynamic / Smart Collections:** koleksi otomatis terisi berdasarkan aturan filter (contoh: *"Semua Komik Elex Media yang Belum Dibaca"* atau *"Semua Buku Rating 5 Bintang"*).
- **Tampilan visual:** kartu koleksi dengan kolase/mosaic sampul isi di dalamnya, urutan kustom, dan *pin* ke Beranda.
- *(Catatan teknis: skema DB sudah punya fondasi awal tabel `tags` & `item_tags` yang nanti bisa diperluas dengan `collection_type` & `rule_json`.)*

---

## 4. Reading Statistics, History & Rating (Lanjutan)
Pengembangan dari halaman Statistik dasar:
- **Reading History / Log Sesi:** timeline kronologis aktivitas baca (kapan mulai, kapan selesai, log halaman/volume per hari).
- **Reading Streak & Heatmap:** kalender konsistensi baca harian/mingguan dan rata-rata durasi menamatkan buku.
- **Rating & Review Lengkap:** skala 1–5 (mendukung setengah bintang / `0.5`), ulasan singkat, distribusi histogram rating di statistik, serta filter "Rating Tertinggi".
- **Year-in-Review / Reading Wrapped:** ringkasan tahunan buku/komik terbaca, total halaman, penulis & penerbit favorit, dan total hemat dari diskon wishlist.

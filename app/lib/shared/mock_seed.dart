import '../core/db/local_database.dart';
import '../core/models/models.dart';

/// Seeds realistic Indonesian collection data matching the Figma Cover-First
/// prototype so first-run Local-Only mode feels immediately alive.
void seedInitialLibraryIfEmpty(LocalDatabase db) {
  if (!db.isEmpty) return;

  final now = DateTime.now().toUtc();
  DateTime daysAgo(int d) => now.subtract(Duration(days: d));

  // -------------------------------------------------------------------------
  // 1. Series
  // -------------------------------------------------------------------------
  const sNaruto = '11111111-1111-4111-8111-111111111001';
  const sOnePiece = '11111111-1111-4111-8111-111111111002';
  const sBumi = '11111111-1111-4111-8111-111111111003';
  const sJjk = '11111111-1111-4111-8111-111111111004';
  const sSolo = '11111111-1111-4111-8111-111111111005';
  const sDoraemon = '11111111-1111-4111-8111-111111111006';

  final seriesList = [
    SeriesModel(
      id: sNaruto,
      name: 'Naruto',
      itemType: SeriesItemType.manga,
      publisher: 'Elex Media Komputindo',
      totalVolumesKnown: 72,
      createdAt: daysAgo(300),
      updatedAt: daysAgo(4),
      syncStatus: SyncStatus.pending,
    ),
    SeriesModel(
      id: sOnePiece,
      name: 'One Piece',
      itemType: SeriesItemType.manga,
      publisher: 'Elex Media Komputindo',
      totalVolumesKnown: 104,
      createdAt: daysAgo(320),
      updatedAt: daysAgo(2),
      syncStatus: SyncStatus.pending,
    ),
    SeriesModel(
      id: sBumi,
      name: 'Serial Bumi',
      itemType: SeriesItemType.bookSeries,
      publisher: 'Gramedia Pustaka Utama',
      totalVolumesKnown: 15,
      createdAt: daysAgo(240),
      updatedAt: daysAgo(6),
      syncStatus: SyncStatus.pending,
    ),
    SeriesModel(
      id: sJjk,
      name: 'Jujutsu Kaisen',
      itemType: SeriesItemType.manga,
      publisher: 'Elex Media Komputindo',
      totalVolumesKnown: 24,
      createdAt: daysAgo(180),
      updatedAt: daysAgo(3),
      syncStatus: SyncStatus.pending,
    ),
    SeriesModel(
      id: sSolo,
      name: 'Solo Leveling',
      itemType: SeriesItemType.comic,
      publisher: 'm&c!',
      totalVolumesKnown: 14,
      createdAt: daysAgo(160),
      updatedAt: daysAgo(5),
      syncStatus: SyncStatus.pending,
    ),
    SeriesModel(
      id: sDoraemon,
      name: 'Doraemon',
      itemType: SeriesItemType.manga,
      publisher: 'Elex Media Komputindo',
      totalVolumesKnown: 45,
      createdAt: daysAgo(280),
      updatedAt: daysAgo(12),
      syncStatus: SyncStatus.pending,
    ),
  ];

  for (final s in seriesList) {
    db.upsertSeries(s, markPending: false);
  }

  // -------------------------------------------------------------------------
  // 2. Standalone Hero & Favorite Books
  // -------------------------------------------------------------------------
  final standaloneItems = [
    ItemModel(
      id: '22222222-2222-4222-8222-222222220001',
      isbn13: '9786020633176',
      title: 'Atomic Habits',
      subtitle: 'Perubahan Kecil yang Memberikan Hasil Luar Biasa',
      authors: 'James Clear',
      publisher: 'Gramedia Pustaka Utama',
      category: ItemCategory.book,
      genre: 'Self-Improvement',
      pageCount: 356,
      publishYear: 2019,
      format: 'Soft Cover',
      metadataSource: MetadataSource.googleBooks,
      ownershipStatus: OwnershipStatus.owned,
      readingStatus: ReadingStatus.reading,
      currentPage: 196,
      shelfLocation: 'Rak A-1',
      condition: 'Sangat Baik',
      purchasePrice: 108000,
      purchaseDate: '2026-01-12',
      purchaseStore: 'Gramedia',
      rating: 5,
      notes:
          'Aturan 2 menit sangat membantu membangun kebiasaan membaca tiap malam sebelum tidur.',
      synopsis:
          'Atomic Habits membuktikan bahwa kebiasaan kecil yang konsisten membentuk perubahan besar melalui sistem yang tepat, bukan sekadar target.',
      startedAt: daysAgo(9),
      createdAt: daysAgo(18),
      updatedAt: daysAgo(0),
    ),
    ItemModel(
      id: '22222222-2222-4222-8222-222222220002',
      isbn13: '9786024246945',
      title: 'Laut Bercerita',
      authors: 'Leila S. Chudori',
      publisher: 'KPG',
      category: ItemCategory.book,
      genre: 'Fiksi Sejarah',
      pageCount: 379,
      publishYear: 2017,
      format: 'Soft Cover',
      metadataSource: MetadataSource.gramedia,
      ownershipStatus: OwnershipStatus.owned,
      readingStatus: ReadingStatus.completed,
      currentPage: 379,
      shelfLocation: 'Rak A-2',
      condition: 'Baik',
      purchasePrice: 115000,
      purchaseDate: '2025-11-05',
      purchaseStore: 'Gramedia',
      rating: 5,
      notes: 'Emosional dan puitis. Bagian kedua dari sudut pandang Asmara luar biasa.',
      synopsis:
          'Novel yang bertutur tentang persahabatan, keluarga yang kehilangan, dan keberanian para aktivis mahasiswa di penghujung 1998.',
      startedAt: daysAgo(45),
      finishedAt: daysAgo(28),
      createdAt: daysAgo(90),
      updatedAt: daysAgo(28),
    ),
    ItemModel(
      id: '22222222-2222-4222-8222-222222220003',
      isbn13: '9786024125189',
      title: 'Filosofi Teras',
      authors: 'Henry Manampiring',
      publisher: 'Penerbit Buku Kompas',
      category: ItemCategory.book,
      genre: 'Filsafat Populer',
      pageCount: 346,
      publishYear: 2018,
      format: 'Soft Cover',
      metadataSource: MetadataSource.googleBooks,
      ownershipStatus: OwnershipStatus.owned,
      readingStatus: ReadingStatus.completed,
      currentPage: 346,
      shelfLocation: 'Rak A-1',
      condition: 'Sangat Baik',
      purchasePrice: 98000,
      purchaseDate: '2025-09-18',
      purchaseStore: 'Tokopedia',
      rating: 5,
      notes: 'Dikotomi kendali Stoikisme disajikan ringan dengan ilustrasi relatable.',
      synopsis:
          'Pengantar filsafat Stoa untuk mengatasi emosi negatif dan membangun mental tangguh di kehidupan modern Indonesia.',
      startedAt: daysAgo(120),
      finishedAt: daysAgo(105),
      createdAt: daysAgo(130),
      updatedAt: daysAgo(105),
    ),
    ItemModel(
      id: '22222222-2222-4222-8222-222222220004',
      isbn13: '9786020382821',
      title: 'Sapiens',
      subtitle: 'Riwayat Singkat Umat Manusia',
      authors: 'Yuval Noah Harari',
      publisher: 'KPG',
      category: ItemCategory.book,
      genre: 'Sejarah',
      pageCount: 525,
      publishYear: 2017,
      format: 'Soft Cover',
      metadataSource: MetadataSource.googleBooks,
      ownershipStatus: OwnershipStatus.owned,
      readingStatus: ReadingStatus.unread,
      currentPage: 0,
      shelfLocation: 'Rak B-1',
      condition: 'Baru',
      purchasePrice: 145000,
      purchaseDate: '2026-02-01',
      purchaseStore: 'Gramedia',
      synopsis:
          'Menelusuri evolusi Homo sapiens dari pemburu-pengumpul hingga menguasai peradaban modern.',
      createdAt: daysAgo(14),
      updatedAt: daysAgo(14),
    ),
  ];

  for (final item in standaloneItems) {
    db.upsertItem(item, markPending: false);
  }

  // -------------------------------------------------------------------------
  // 3. Series Volumes (sample representative volumes with gaps to track!)
  // -------------------------------------------------------------------------
  // Naruto: owned volumes with intentional gaps (4, 7, 11, 14, ...)
  final narutoGaps = {4, 7, 11, 14};
  for (var vol = 1; vol <= 18; vol++) {
    if (narutoGaps.contains(vol)) continue;
    final completed = vol <= 12;
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000001${vol.toString().padLeft(3, '0')}',
        seriesId: sNaruto,
        isbn13: '978602020${vol.toString().padLeft(4, '0')}',
        title: 'Naruto Vol. $vol',
        authors: 'Masashi Kishimoto',
        publisher: 'Elex Media Komputindo',
        category: ItemCategory.manga,
        genre: 'Shonen, Action',
        volumeNumber: vol,
        pageCount: 192,
        format: 'Komik Soft Cover',
        metadataSource: MetadataSource.anilist,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus:
            completed ? ReadingStatus.completed : ReadingStatus.unread,
        currentPage: completed ? 192 : 0,
        shelfLocation: 'Rak Komik 1',
        purchasePrice: 40000,
        purchaseStore: 'Gramedia',
        rating: completed ? 5 : null,
        finishedAt: completed ? daysAgo(vol * 6) : null,
        createdAt: daysAgo(200 - vol),
        updatedAt: daysAgo(vol * 2),
      ),
      markPending: false,
    );
  }

  // Add Naruto Vol. 42 & 58 so search-per-volume ("Naruto 42") shines!
  for (final vol in [42, 58]) {
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000001${vol.toString().padLeft(3, '0')}',
        seriesId: sNaruto,
        isbn13: '978602024${vol.toString().padLeft(4, '0')}',
        title: 'Naruto Vol. $vol',
        authors: 'Masashi Kishimoto',
        publisher: 'Elex Media Komputindo',
        category: ItemCategory.manga,
        genre: 'Shonen, Action',
        volumeNumber: vol,
        pageCount: 196,
        format: 'Komik Soft Cover',
        metadataSource: MetadataSource.anilist,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus:
            vol == 42 ? ReadingStatus.completed : ReadingStatus.reading,
        currentPage: vol == 42 ? 196 : 84,
        shelfLocation: 'Rak Komik 2',
        purchasePrice: 45000,
        purchaseStore: 'Tokopedia',
        rating: 5,
        finishedAt: vol == 42 ? daysAgo(15) : null,
        createdAt: daysAgo(60),
        updatedAt: daysAgo(3),
      ),
      markPending: false,
    );
  }

  // One Piece (representative sample)
  for (var vol = 100; vol <= 104; vol++) {
    if (vol == 102) continue; // gap!
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000002${vol.toString().padLeft(3, '0')}',
        seriesId: sOnePiece,
        isbn13: '97862300${vol.toString().padLeft(5, '0')}',
        title: 'One Piece Vol. $vol',
        authors: 'Eiichiro Oda',
        publisher: 'Elex Media Komputindo',
        category: ItemCategory.manga,
        genre: 'Adventure, Shonen',
        volumeNumber: vol,
        pageCount: 208,
        format: 'Komik Soft Cover',
        metadataSource: MetadataSource.anilist,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus:
            vol <= 103 ? ReadingStatus.completed : ReadingStatus.reading,
        currentPage: vol <= 103 ? 208 : 112,
        shelfLocation: 'Rak Komik 3',
        purchasePrice: 45000,
        purchaseStore: 'Gramedia',
        rating: 5,
        finishedAt: vol <= 103 ? daysAgo((105 - vol) * 14) : null,
        createdAt: daysAgo(110),
        updatedAt: daysAgo(2),
      ),
      markPending: false,
    );
  }

  // Serial Bumi (Tere Liye)
  final bumiTitles = [
    'Bumi',
    'Bulan',
    'Matahari',
    'Bintang',
    'Ceros dan Batozar',
    'Komet',
    'Komet Minor',
    'Selena',
  ];
  for (var i = 0; i < bumiTitles.length; i++) {
    final vol = i + 1;
    final done = vol <= 6;
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000003${vol.toString().padLeft(3, '0')}',
        seriesId: sBumi,
        title: bumiTitles[i],
        authors: 'Tere Liye',
        publisher: 'Gramedia Pustaka Utama',
        category: ItemCategory.book,
        genre: 'Fantasi',
        volumeNumber: vol,
        pageCount: 400,
        format: 'Soft Cover',
        metadataSource: MetadataSource.gramedia,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus: done ? ReadingStatus.completed : ReadingStatus.unread,
        currentPage: done ? 400 : 0,
        shelfLocation: 'Rak Fantasi',
        purchasePrice: 95000,
        purchaseStore: 'Gramedia',
        rating: done ? 4 : null,
        finishedAt: done ? daysAgo(vol * 18) : null,
        createdAt: daysAgo(200 - vol * 5),
        updatedAt: daysAgo(vol * 3),
      ),
      markPending: false,
    );
  }

  // Jujutsu Kaisen (sample volumes)
  for (var vol = 18; vol <= 23; vol++) {
    final done = vol <= 21;
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000004${vol.toString().padLeft(3, '0')}',
        seriesId: sJjk,
        title: 'Jujutsu Kaisen Vol. $vol',
        authors: 'Gege Akutami',
        publisher: 'Elex Media Komputindo',
        category: ItemCategory.manga,
        genre: 'Dark Fantasy, Action',
        volumeNumber: vol,
        pageCount: 192,
        format: 'Komik Soft Cover',
        metadataSource: MetadataSource.anilist,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus: done ? ReadingStatus.completed : ReadingStatus.unread,
        currentPage: done ? 192 : 0,
        shelfLocation: 'Rak Komik 4',
        purchasePrice: 45000,
        purchaseStore: 'Gramedia',
        finishedAt: done ? daysAgo(vol * 4) : null,
        createdAt: daysAgo(90),
        updatedAt: daysAgo(5),
      ),
      markPending: false,
    );
  }

  // Solo Leveling
  for (var vol = 1; vol <= 6; vol++) {
    final done = vol <= 5;
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000005${vol.toString().padLeft(3, '0')}',
        seriesId: sSolo,
        title: 'Solo Leveling Vol. $vol',
        authors: 'Chugong / Dubu',
        publisher: 'm&c!',
        category: ItemCategory.comic,
        genre: 'Fantasy, Action',
        volumeNumber: vol,
        pageCount: 312,
        format: 'Full Color',
        metadataSource: MetadataSource.anilist,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus: done ? ReadingStatus.completed : ReadingStatus.reading,
        currentPage: done ? 312 : 148,
        shelfLocation: 'Rak Komik 4',
        purchasePrice: 125000,
        purchaseStore: 'Gramedia',
        finishedAt: done ? daysAgo(vol * 10) : null,
        createdAt: daysAgo(120),
        updatedAt: daysAgo(4),
      ),
      markPending: false,
    );
  }

  // Doraemon
  for (var vol = 1; vol <= 5; vol++) {
    db.upsertItem(
      ItemModel(
        id: '33333333-3333-4333-8333-000000006${vol.toString().padLeft(3, '0')}',
        seriesId: sDoraemon,
        title: 'Doraemon Vol. $vol',
        authors: 'Fujiko F. Fujio',
        publisher: 'Elex Media Komputindo',
        category: ItemCategory.manga,
        genre: 'Comedy, Slice of Life',
        volumeNumber: vol,
        pageCount: 192,
        format: 'Komik Soft Cover',
        metadataSource: MetadataSource.gramedia,
        ownershipStatus: OwnershipStatus.owned,
        readingStatus: ReadingStatus.completed,
        currentPage: 192,
        shelfLocation: 'Rak Komik 1',
        purchasePrice: 32000,
        purchaseStore: 'Gramedia',
        finishedAt: daysAgo(vol * 20),
        createdAt: daysAgo(240),
        updatedAt: daysAgo(12),
      ),
      markPending: false,
    );
  }

  // -------------------------------------------------------------------------
  // 4. Wishlist Items + Store Links + Price History (matching Figma)
  // -------------------------------------------------------------------------
  final wishlistItems = [
    ItemModel(
      id: '44444444-4444-4444-8444-000000000001',
      title: 'One Piece Red: Grand Characters',
      authors: 'Eiichiro Oda',
      publisher: 'Elex Media Komputindo',
      category: ItemCategory.manga,
      genre: 'Data Book',
      pageCount: 268,
      format: 'Soft Cover',
      metadataSource: MetadataSource.gramedia,
      ownershipStatus: OwnershipStatus.wishlist,
      readingStatus: ReadingStatus.unread,
      synopsis: 'Panduan karakter dan dunia One Piece edisi spesial Red.',
      createdAt: daysAgo(30),
      updatedAt: daysAgo(1),
    ),
    ItemModel(
      id: '44444444-4444-4444-8444-000000000002',
      title: 'One Piece Blue: Grand Data File',
      authors: 'Eiichiro Oda',
      publisher: 'Elex Media Komputindo',
      category: ItemCategory.manga,
      genre: 'Data Book',
      pageCount: 244,
      format: 'Soft Cover',
      metadataSource: MetadataSource.gramedia,
      ownershipStatus: OwnershipStatus.wishlist,
      readingStatus: ReadingStatus.unread,
      synopsis: 'Ensiklopedia karakter, kapal, dan jurus awal Grand Line.',
      createdAt: daysAgo(28),
      updatedAt: daysAgo(1),
    ),
    ItemModel(
      id: '44444444-4444-4444-8444-000000000003',
      seriesId: sJjk,
      title: 'Jujutsu Kaisen Vol. 24',
      authors: 'Gege Akutami',
      publisher: 'Elex Media Komputindo',
      category: ItemCategory.manga,
      volumeNumber: 24,
      pageCount: 192,
      metadataSource: MetadataSource.gramedia,
      ownershipStatus: OwnershipStatus.wishlist,
      readingStatus: ReadingStatus.unread,
      createdAt: daysAgo(16),
      updatedAt: daysAgo(1),
    ),
    ItemModel(
      id: '44444444-4444-4444-8444-000000000004',
      title: 'Filosofi Teras (Edisi Hardcover)',
      authors: 'Henry Manampiring',
      publisher: 'Penerbit Buku Kompas',
      category: ItemCategory.book,
      genre: 'Filsafat Populer',
      pageCount: 356,
      format: 'Hard Cover',
      metadataSource: MetadataSource.gramedia,
      ownershipStatus: OwnershipStatus.wishlist,
      readingStatus: ReadingStatus.unread,
      createdAt: daysAgo(20),
      updatedAt: daysAgo(2),
    ),
  ];

  for (final item in wishlistItems) {
    db.upsertItem(item, markPending: false);
  }

  final links = [
    WishlistLinkModel(
      id: '55555555-5555-4555-8555-000000000001',
      itemId: '44444444-4444-4444-8444-000000000001',
      storeName: StoreName.gramedia,
      productUrl: 'https://www.gramedia.com/products/one-piece-red',
      searchQuery: 'One Piece Red',
      targetPrice: 60000,
      currentPrice: 54000,
      originalPrice: 75000,
      discountPct: 28,
      isInStock: true,
      lastCheckedAt: now,
      createdAt: daysAgo(30),
      updatedAt: daysAgo(0),
    ),
    WishlistLinkModel(
      id: '55555555-5555-4555-8555-000000000002',
      itemId: '44444444-4444-4444-8444-000000000001',
      storeName: StoreName.tokopedia,
      productUrl: 'https://www.tokopedia.com/search?q=One%20Piece%20Red',
      searchQuery: 'One Piece Red',
      targetPrice: 60000,
      currentPrice: 62000,
      originalPrice: 75000,
      discountPct: 17,
      isInStock: true,
      lastCheckedAt: daysAgo(1),
      createdAt: daysAgo(25),
      updatedAt: daysAgo(1),
    ),
    WishlistLinkModel(
      id: '55555555-5555-4555-8555-000000000003',
      itemId: '44444444-4444-4444-8444-000000000002',
      storeName: StoreName.gramedia,
      productUrl: 'https://www.gramedia.com/products/one-piece-blue',
      searchQuery: 'One Piece Blue',
      targetPrice: 58000,
      currentPrice: 56000,
      originalPrice: 72000,
      discountPct: 22,
      isInStock: true,
      lastCheckedAt: now,
      createdAt: daysAgo(28),
      updatedAt: daysAgo(0),
    ),
    WishlistLinkModel(
      id: '55555555-5555-4555-8555-000000000004',
      itemId: '44444444-4444-4444-8444-000000000003',
      storeName: StoreName.gramedia,
      productUrl: 'https://www.gramedia.com/products/jujutsu-kaisen-24',
      searchQuery: 'Jujutsu Kaisen 24',
      targetPrice: 38000,
      currentPrice: 36000,
      originalPrice: 45000,
      discountPct: 20,
      isInStock: true,
      lastCheckedAt: now,
      createdAt: daysAgo(16),
      updatedAt: daysAgo(0),
    ),
    WishlistLinkModel(
      id: '55555555-5555-4555-8555-000000000005',
      itemId: '44444444-4444-4444-8444-000000000004',
      storeName: StoreName.gramedia,
      productUrl: 'https://www.gramedia.com/products/filosofi-teras-hardcover',
      searchQuery: 'Filosofi Teras Hardcover',
      targetPrice: 120000,
      currentPrice: 112000,
      originalPrice: 149000,
      discountPct: 25,
      isInStock: true,
      lastCheckedAt: now,
      createdAt: daysAgo(20),
      updatedAt: daysAgo(1),
    ),
  ];

  for (final link in links) {
    db.upsertWishlistLink(link, markPending: false);
  }

  // 6-month price history for One Piece Red
  final redPrices = <double>[75000, 75000, 68000, 70000, 60000, 54000];
  for (var i = 0; i < redPrices.length; i++) {
    final price = redPrices[i];
    final disc = ((75000 - price) / 75000) * 100;
    db.insertPriceHistory(
      PriceHistoryPoint(
        id: '66666666-6666-4666-8666-00000000000${i + 1}',
        wishlistLinkId: '55555555-5555-4555-8555-000000000001',
        price: price,
        originalPrice: 75000,
        discountPct: disc,
        checkedAt: daysAgo((5 - i) * 30),
      ),
    );
  }

  // 6-month price history for Filosofi Teras Hardcover
  final ftPrices = <double>[149000, 149000, 135000, 140000, 125000, 112000];
  for (var i = 0; i < ftPrices.length; i++) {
    final price = ftPrices[i];
    final disc = ((149000 - price) / 149000) * 100;
    db.insertPriceHistory(
      PriceHistoryPoint(
        id: '66666666-6666-4666-8666-00000000001${i + 1}',
        wishlistLinkId: '55555555-5555-4555-8555-000000000005',
        price: price,
        originalPrice: 149000,
        discountPct: disc,
        checkedAt: daysAgo((5 - i) * 30),
      ),
    );
  }

  // Initial discount alert notification
  db.upsertNotification(
    AppNotification(
      id: '77777777-7777-4777-8777-000000000001',
      wishlistLinkId: '55555555-5555-4555-8555-000000000001',
      title: 'Diskon 28%! One Piece Red',
      message:
          'Harga turun ke Rp 54.000 di Gramedia (di bawah target Rp 60.000).',
      oldPrice: 75000,
      newPrice: 54000,
      createdAt: daysAgo(0),
      updatedAt: daysAgo(0),
    ),
  );

  // Default preferences in app_settings
  db.setSetting('sync_mode', SyncMode.localOnly.dbValue);
  db.setSetting('theme_mode', ThemePreference.dark.dbValue);
  db.setSetting('group_series', 'true');
  db.setSetting('auto_promo_check', 'true');
  db.setSetting('price_alert_enabled', 'true');
  db.setSetting('annual_reading_goal', '100');
}

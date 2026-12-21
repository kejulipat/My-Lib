import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

/// Complete local SQLite wrapper matching `docs/LOCAL_DATABASE_SCHEMA.sql` 1:1.
/// Uses `package:sqlite3` directly so no `build_runner` `.g.dart` files are required.
class LocalDatabase {
  LocalDatabase._(this._db, {this.dbPath});

  final Database _db;
  final String? dbPath;
  static const Uuid _uuid = Uuid();

  static String generateId() => _uuid.v4();

  /// Opens (or creates) the persistent SQLite file on Android/Windows.
  static Future<LocalDatabase> open({String fileName = 'my_lib.db'}) async {
    final dir = await getApplicationDocumentsDirectory();
    final myLibDir = Directory(p.join(dir.path, 'MyLib'));
    if (!await myLibDir.exists()) {
      await myLibDir.create(recursive: true);
    }
    final path = p.join(myLibDir.path, fileName);
    final db = sqlite3.open(path);
    final instance = LocalDatabase._(db, dbPath: path);
    instance._initializeSchema();
    return instance;
  }

  /// Opens an ephemeral in-memory SQLite database (useful for tests/previews).
  factory LocalDatabase.inMemory() {
    final db = sqlite3.openInMemory();
    final instance = LocalDatabase._(db);
    instance._initializeSchema();
    return instance;
  }

  void close() => _db.dispose();

  void _initializeSchema() {
    _db.execute('PRAGMA foreign_keys = ON;');

    // 1. Series
    _db.execute('''
      CREATE TABLE IF NOT EXISTS series (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        name TEXT NOT NULL,
        item_type TEXT NOT NULL DEFAULT 'comic'
          CHECK (item_type IN ('book_series', 'comic', 'manga', 'light_novel', 'magazine', 'other')),
        publisher TEXT,
        total_volumes_known INTEGER,
        cover_url TEXT,
        local_cover_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK (sync_status IN ('pending', 'synced', 'error'))
      );
    ''');

    // 2. Items
    _db.execute('''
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
    ''');

    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_items_isbn_13 ON items(isbn_13);',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_items_series ON items(series_id, volume_number);',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_items_status ON items(ownership_status, reading_status);',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_items_sync ON items(sync_status, updated_at);',
    );

    // 3. Wishlist Store Links
    _db.execute('''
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
        is_in_stock INTEGER NOT NULL DEFAULT 1,
        notify_enabled INTEGER NOT NULL DEFAULT 1,
        last_checked_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK (sync_status IN ('pending', 'synced', 'error'))
      );
    ''');

    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_wishlist_item ON wishlist_links(item_id);',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_wishlist_sync ON wishlist_links(sync_status, updated_at);',
    );

    // 4. Price History (append-only)
    _db.execute('''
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
    ''');

    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_price_history_link ON price_history(wishlist_link_id, checked_at DESC);',
    );

    // 5. Notifications
    _db.execute('''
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
    ''');

    // 6. Custom Tags / Shelves
    _db.execute('''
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
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS item_tags (
        item_id TEXT NOT NULL REFERENCES items(id) ON DELETE CASCADE,
        tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK (sync_status IN ('pending', 'synced', 'error')),
        PRIMARY KEY (item_id, tag_id)
      );
    ''');

    // 7. Sync Metadata & App Settings
    _db.execute('''
      CREATE TABLE IF NOT EXISTS sync_state (
        table_name TEXT PRIMARY KEY,
        last_pulled_at TEXT,
        last_error TEXT
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');
  }

  // -------------------------------------------------------------------------
  // Generic SQL helper
  // -------------------------------------------------------------------------

  void _upsertMap(String table, Map<String, Object?> map) {
    final columns = map.keys.toList();
    final placeholders = List.filled(columns.length, '?').join(', ');
    final sql =
        'INSERT OR REPLACE INTO $table (${columns.join(', ')}) VALUES ($placeholders)';
    _db.execute(sql, columns.map((k) => map[k]).toList());
  }

  Map<String, Object?> _rowToMap(Row row) {
    final map = <String, Object?>{};
    for (final key in row.keys) {
      map[key] = row[key];
    }
    return map;
  }

  // -------------------------------------------------------------------------
  // Series CRUD
  // -------------------------------------------------------------------------

  List<SeriesModel> getAllSeries({bool includeDeleted = false}) {
    final where = includeDeleted ? '' : 'WHERE deleted_at IS NULL';
    final rows = _db.select('SELECT * FROM series $where ORDER BY name ASC');
    return rows.map((r) => SeriesModel.fromMap(_rowToMap(r))).toList();
  }

  SeriesModel? getSeriesById(String id) {
    final rows = _db.select(
      'SELECT * FROM series WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      [id],
    );
    if (rows.isEmpty) return null;
    return SeriesModel.fromMap(_rowToMap(rows.first));
  }

  void upsertSeries(
    SeriesModel series, {
    bool markPending = true,
  }) {
    final now = DateTime.now().toUtc();
    final record = markPending
        ? series.copyWith(updatedAt: now, syncStatus: SyncStatus.pending)
        : series;
    _upsertMap('series', record.toLocalMap());
  }

  void softDeleteSeries(String id) {
    final now = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      "UPDATE series SET deleted_at = ?, updated_at = ?, sync_status = 'pending' WHERE id = ?",
      [now, now, id],
    );
  }

  // -------------------------------------------------------------------------
  // Items CRUD & Search
  // -------------------------------------------------------------------------

  List<ItemModel> getAllItems({
    bool includeDeleted = false,
    OwnershipStatus? ownershipStatus,
    ReadingStatus? readingStatus,
    ItemCategory? category,
  }) {
    final clauses = <String>[];
    final args = <Object?>[];

    if (!includeDeleted) clauses.add('deleted_at IS NULL');
    if (ownershipStatus != null) {
      clauses.add('ownership_status = ?');
      args.add(ownershipStatus.dbValue);
    }
    if (readingStatus != null) {
      clauses.add('reading_status = ?');
      args.add(readingStatus.dbValue);
    }
    if (category != null) {
      clauses.add('category = ?');
      args.add(category.dbValue);
    }

    final where = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    final rows = _db.select(
      'SELECT * FROM items $where ORDER BY updated_at DESC, title ASC',
      args,
    );
    return rows.map((r) => ItemModel.fromMap(_rowToMap(r))).toList();
  }

  ItemModel? getItemById(String id) {
    final rows = _db.select(
      'SELECT * FROM items WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      [id],
    );
    if (rows.isEmpty) return null;
    return ItemModel.fromMap(_rowToMap(rows.first));
  }

  ItemModel? findItemByIsbn(String isbn) {
    final clean = isbn.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (clean.isEmpty) return null;
    final rows = _db.select(
      'SELECT * FROM items WHERE deleted_at IS NULL AND (isbn_13 = ? OR isbn_10 = ?) LIMIT 1',
      [clean, clean],
    );
    if (rows.isEmpty) return null;
    return ItemModel.fromMap(_rowToMap(rows.first));
  }

  List<ItemModel> getItemsBySeries(String seriesId) {
    final rows = _db.select(
      'SELECT * FROM items WHERE series_id = ? AND deleted_at IS NULL ORDER BY COALESCE(volume_number, 999999) ASC, title ASC',
      [seriesId],
    );
    return rows.map((r) => ItemModel.fromMap(_rowToMap(r))).toList();
  }

  /// Searches items strictly at the per-volume level (e.g. "Naruto 42").
  List<ItemModel> searchItems(
    String query, {
    ItemCategory? category,
    OwnershipStatus? ownershipStatus,
  }) {
    final trimmed = query.trim().toLowerCase();
    final items = getAllItems(
      category: category,
      ownershipStatus: ownershipStatus,
    );
    if (trimmed.isEmpty) return items;

    final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return items.where((item) {
      final haystack = [
        item.title,
        item.subtitle ?? '',
        item.authors ?? '',
        item.publisher ?? '',
        item.genre ?? '',
        item.isbn13 ?? '',
        item.isbn10 ?? '',
        item.volumeNumber?.toString() ?? '',
      ].join(' ').toLowerCase();
      return tokens.every((t) => haystack.contains(t));
    }).toList();
  }

  void upsertItem(ItemModel item, {bool markPending = true}) {
    final now = DateTime.now().toUtc();
    final record = markPending
        ? item.copyWith(updatedAt: now, syncStatus: SyncStatus.pending)
        : item;
    _upsertMap('items', record.toLocalMap());
  }

  void softDeleteItem(String id) {
    final now = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      "UPDATE items SET deleted_at = ?, updated_at = ?, sync_status = 'pending' WHERE id = ?",
      [now, now, id],
    );
  }

  /// Builds entries for the Library Cover Wall.
  /// When [groupSeries] is true AND [searchQuery] is empty, multi-volume items
  /// belonging to a series collapse into one `SeriesGroupSummary` card.
  /// Typing a search query automatically un-groups results per volume.
  List<LibraryEntry> buildLibraryEntries({
    required bool groupSeries,
    String searchQuery = '',
    ItemCategory? category,
    OwnershipStatus? ownershipStatus,
    ReadingStatus? readingStatus,
  }) {
    final filtered = searchItems(
      searchQuery,
      category: category,
      ownershipStatus: ownershipStatus,
    ).where((item) {
      if (readingStatus != null && item.readingStatus != readingStatus) {
        return false;
      }
      return true;
    }).toList();

    final shouldGroup = groupSeries && searchQuery.trim().isEmpty;
    if (!shouldGroup) {
      return filtered.map(LibraryEntry.single).toList();
    }

    final seriesMap = {for (final s in getAllSeries()) s.id: s};
    final grouped = <String, List<ItemModel>>{};
    final standalone = <ItemModel>[];

    for (final item in filtered) {
      final sid = item.seriesId;
      if (sid != null && seriesMap.containsKey(sid)) {
        grouped.putIfAbsent(sid, () => []).add(item);
      } else {
        standalone.add(item);
      }
    }

    final entries = <LibraryEntry>[];
    for (final entry in grouped.entries) {
      final series = seriesMap[entry.key]!;
      final volumes = [...entry.value]..sort(
          (a, b) =>
              (a.volumeNumber ?? 999999).compareTo(b.volumeNumber ?? 999999),
        );
      entries.add(
        LibraryEntry.series(
          SeriesGroupSummary(series: series, volumes: volumes),
        ),
      );
    }
    for (final item in standalone) {
      entries.add(LibraryEntry.single(item));
    }
    return entries;
  }

  /// Aggregates all series summaries for Home poster rails & Series Detail.
  List<SeriesGroupSummary> getSeriesSummaries() {
    final allSeries = getAllSeries();
    return allSeries.map((s) {
      final vols = getItemsBySeries(s.id);
      return SeriesGroupSummary(series: s, volumes: vols);
    }).toList();
  }

  // -------------------------------------------------------------------------
  // Wishlist Links, Price History & Notifications
  // -------------------------------------------------------------------------

  List<WishlistLinkModel> getAllWishlistLinks({bool includeDeleted = false}) {
    final where = includeDeleted ? '' : 'WHERE deleted_at IS NULL';
    final rows = _db.select(
      'SELECT * FROM wishlist_links $where ORDER BY discount_pct DESC, updated_at DESC',
    );
    return rows.map((r) => WishlistLinkModel.fromMap(_rowToMap(r))).toList();
  }

  List<WishlistLinkModel> getWishlistLinksForItem(String itemId) {
    final rows = _db.select(
      'SELECT * FROM wishlist_links WHERE item_id = ? AND deleted_at IS NULL ORDER BY COALESCE(current_price, 999999999) ASC',
      [itemId],
    );
    return rows.map((r) => WishlistLinkModel.fromMap(_rowToMap(r))).toList();
  }

  void upsertWishlistLink(WishlistLinkModel link, {bool markPending = true}) {
    final now = DateTime.now().toUtc();
    final record = markPending
        ? link.copyWith(updatedAt: now, syncStatus: SyncStatus.pending)
        : link;
    _upsertMap('wishlist_links', record.toLocalMap());
  }

  void softDeleteWishlistLink(String id) {
    final now = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      "UPDATE wishlist_links SET deleted_at = ?, updated_at = ?, sync_status = 'pending' WHERE id = ?",
      [now, now, id],
    );
  }

  List<PriceHistoryPoint> getPriceHistory(String wishlistLinkId) {
    final rows = _db.select(
      'SELECT * FROM price_history WHERE wishlist_link_id = ? ORDER BY checked_at ASC',
      [wishlistLinkId],
    );
    return rows.map((r) => PriceHistoryPoint.fromMap(_rowToMap(r))).toList();
  }

  void insertPriceHistory(PriceHistoryPoint point) {
    _upsertMap('price_history', point.toLocalMap());
  }

  List<AppNotification> getNotifications() {
    final rows = _db.select(
      'SELECT * FROM notifications ORDER BY created_at DESC LIMIT 50',
    );
    return rows.map((r) => AppNotification.fromMap(_rowToMap(r))).toList();
  }

  void upsertNotification(AppNotification notif) {
    _upsertMap('notifications', notif.toLocalMap());
  }

  void markNotificationRead(String id) {
    final now = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      "UPDATE notifications SET is_read = 1, updated_at = ?, sync_status = 'pending' WHERE id = ?",
      [now, id],
    );
  }

  // -------------------------------------------------------------------------
  // Tags & Item Tags
  // -------------------------------------------------------------------------

  List<TagModel> getAllTags() {
    final rows = _db.select(
      'SELECT * FROM tags WHERE deleted_at IS NULL ORDER BY name ASC',
    );
    return rows.map((r) => TagModel.fromMap(_rowToMap(r))).toList();
  }

  void upsertTag(TagModel tag) {
    _upsertMap('tags', tag.toLocalMap());
  }

  void upsertItemTag(ItemTagModel itemTag) {
    _upsertMap('item_tags', itemTag.toLocalMap());
  }

  // -------------------------------------------------------------------------
  // Settings & Sync State
  // -------------------------------------------------------------------------

  String? getSetting(String key) {
    final rows = _db.select(
      'SELECT value FROM app_settings WHERE key = ? LIMIT 1',
      [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  void setSetting(String key, String value) {
    _db.execute(
      'INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)',
      [key, value],
    );
  }

  String? getLastPulledAt(String tableName) {
    final rows = _db.select(
      'SELECT last_pulled_at FROM sync_state WHERE table_name = ? LIMIT 1',
      [tableName],
    );
    if (rows.isEmpty) return null;
    return rows.first['last_pulled_at'] as String?;
  }

  void setSyncState(String tableName, {String? lastPulledAt, String? error}) {
    _db.execute(
      'INSERT OR REPLACE INTO sync_state (table_name, last_pulled_at, last_error) VALUES (?, ?, ?)',
      [tableName, lastPulledAt, error],
    );
  }

  int countPendingChanges() {
    const tables = [
      'series',
      'items',
      'wishlist_links',
      'price_history',
      'notifications',
      'tags',
      'item_tags',
    ];
    var total = 0;
    for (final t in tables) {
      final res = _db.select(
        "SELECT COUNT(*) AS cnt FROM $t WHERE sync_status = 'pending'",
      );
      total += (res.first['cnt'] as int?) ?? 0;
    }
    return total;
  }

  List<Map<String, Object?>> getPendingRows(String table) {
    final rows = _db.select(
      "SELECT * FROM $table WHERE sync_status = 'pending'",
    );
    return rows.map(_rowToMap).toList();
  }

  void markRowSynced(String table, String id) {
    _db.execute(
      "UPDATE $table SET sync_status = 'synced' WHERE id = ?",
      [id],
    );
  }

  void markItemTagSynced(String itemId, String tagId) {
    _db.execute(
      "UPDATE item_tags SET sync_status = 'synced' WHERE item_id = ? AND tag_id = ?",
      [itemId, tagId],
    );
  }

  /// Assigns [userId] to all local rows and marks them pending for initial push.
  void assignUserIdForCloudSwitch(String userId) {
    const tablesWithUser = [
      'series',
      'items',
      'wishlist_links',
      'price_history',
      'notifications',
      'tags',
    ];
    for (final t in tablesWithUser) {
      _db.execute(
        "UPDATE $t SET user_id = ?, sync_status = 'pending' WHERE user_id IS NULL OR user_id != ?",
        [userId, userId],
      );
    }
  }

  /// Applies a remote row using Last-Write-Wins based on `updated_at`.
  void applyRemoteRow(String table, Map<String, Object?> remoteRow) {
    if (table == 'price_history') {
      final map = Map<String, Object?>.from(remoteRow);
      map['is_in_stock'] = (remoteRow['is_in_stock'] == true ||
              remoteRow['is_in_stock'] == 1)
          ? 1
          : 0;
      map['sync_status'] = 'synced';
      _upsertMap('price_history', map);
      return;
    }

    if (table == 'item_tags') {
      final itemId = remoteRow['item_id'] as String?;
      final tagId = remoteRow['tag_id'] as String?;
      if (itemId == null || tagId == null) return;
      final existing = _db.select(
        'SELECT updated_at FROM item_tags WHERE item_id = ? AND tag_id = ? LIMIT 1',
        [itemId, tagId],
      );
      final remoteUpdated =
          DateTime.tryParse(remoteRow['updated_at']?.toString() ?? '')?.toUtc();
      if (existing.isNotEmpty) {
        final localUpdated =
            DateTime.tryParse(existing.first['updated_at']?.toString() ?? '')
                ?.toUtc();
        if (localUpdated != null &&
            remoteUpdated != null &&
            localUpdated.isAfter(remoteUpdated)) {
          return;
        }
      }
      final map = Map<String, Object?>.from(remoteRow);
      map['sync_status'] = 'synced';
      _upsertMap('item_tags', map);
      return;
    }

    final id = remoteRow['id'] as String?;
    if (id == null) return;
    final hasLocalCover = table == 'series' || table == 'items';
    final existing = _db.select(
      hasLocalCover
          ? 'SELECT updated_at, local_cover_path FROM $table WHERE id = ? LIMIT 1'
          : 'SELECT updated_at FROM $table WHERE id = ? LIMIT 1',
      [id],
    );
    String? preservedLocalCover;
    final remoteUpdated =
        DateTime.tryParse(remoteRow['updated_at']?.toString() ?? '')?.toUtc();
    if (existing.isNotEmpty) {
      final localUpdated =
          DateTime.tryParse(existing.first['updated_at']?.toString() ?? '')
              ?.toUtc();
      if (localUpdated != null &&
          remoteUpdated != null &&
          localUpdated.isAfter(remoteUpdated)) {
        return; // Local change is newer -> keep local.
      }
      if (hasLocalCover) {
        preservedLocalCover = existing.first['local_cover_path'] as String?;
      }
    }

    final localMap = <String, Object?>{};
    switch (table) {
      case 'series':
        localMap.addAll(
          SeriesModel.fromMap({
            ...remoteRow,
            'local_cover_path':
                remoteRow['local_cover_path'] ?? preservedLocalCover,
            'sync_status': 'synced',
          }).toLocalMap(),
        );
        break;
      case 'items':
        localMap.addAll(
          ItemModel.fromMap({
            ...remoteRow,
            'local_cover_path':
                remoteRow['local_cover_path'] ?? preservedLocalCover,
            'sync_status': 'synced',
          }).toLocalMap(),
        );
        break;
      case 'wishlist_links':
        localMap.addAll(
          WishlistLinkModel.fromMap({...remoteRow, 'sync_status': 'synced'})
              .toLocalMap(),
        );
        break;
      case 'notifications':
        localMap.addAll(
          AppNotification.fromMap({...remoteRow, 'sync_status': 'synced'})
              .toLocalMap(),
        );
        break;
      case 'tags':
        localMap.addAll(
          TagModel.fromMap({...remoteRow, 'sync_status': 'synced'})
              .toLocalMap(),
        );
        break;
      default:
        return;
    }
    _upsertMap(table, localMap);
  }

  // -------------------------------------------------------------------------
  // Statistics & CSV Export
  // -------------------------------------------------------------------------

  CollectionStats computeStats({int annualGoal = 100}) {
    final all = getAllItems();
    final owned = all
        .where((i) => i.ownershipStatus == OwnershipStatus.owned)
        .toList();
    final wishlist = all
        .where((i) => i.ownershipStatus == OwnershipStatus.wishlist)
        .toList();

    final booksOwned = owned.where((i) => !i.category.isComicLike).toList();
    final comicsOwned = owned.where((i) => i.category.isComicLike).toList();
    final read = owned
        .where((i) => i.readingStatus == ReadingStatus.completed)
        .toList();
    final booksRead = read.where((i) => !i.category.isComicLike).toList();
    final comicsRead = read.where((i) => i.category.isComicLike).toList();

    final estimatedValue = owned.fold<double>(
      0,
      (sum, item) => sum + ((item.purchasePrice ?? 0) * item.quantity),
    );

    final pubCounts = <String, int>{};
    for (final item in owned) {
      final pub = (item.publisher ?? '').trim();
      if (pub.isEmpty) continue;
      pubCounts[pub] = (pubCounts[pub] ?? 0) + 1;
    }
    final topPublishers = pubCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final monthly = List<int>.filled(12, 0);
    for (final item in read) {
      final month = (item.finishedAt ?? item.updatedAt).month;
      if (month >= 1 && month <= 12) {
        monthly[month - 1] += 1;
      }
    }

    return CollectionStats(
      totalOwned: owned.length,
      totalBooksOwned: booksOwned.length,
      totalComicsOwned: comicsOwned.length,
      totalRead: read.length,
      totalBooksRead: booksRead.length,
      totalComicsRead: comicsRead.length,
      totalWishlist: wishlist.length,
      estimatedValue: estimatedValue,
      annualGoal: annualGoal,
      topPublishers: topPublishers.take(5).toList(),
      monthlyReadCounts: monthly,
    );
  }

  String exportItemsToCsv() {
    final items = getAllItems();
    final rows = <List<Object?>>[
      [
        'id',
        'title',
        'authors',
        'publisher',
        'category',
        'volume_number',
        'isbn_13',
        'ownership_status',
        'reading_status',
        'current_page',
        'page_count',
        'purchase_price',
        'purchase_store',
        'shelf_location',
        'rating',
        'notes',
      ],
      for (final item in items)
        [
          item.id,
          item.title,
          item.authors ?? '',
          item.publisher ?? '',
          item.category.dbValue,
          item.volumeNumber ?? '',
          item.isbn13 ?? '',
          item.ownershipStatus.dbValue,
          item.readingStatus.dbValue,
          item.currentPage,
          item.pageCount ?? '',
          item.purchasePrice ?? '',
          item.purchaseStore ?? '',
          item.shelfLocation ?? '',
          item.rating ?? '',
          item.notes ?? '',
        ],
    ];
    return const ListToCsvConverter().convert(rows);
  }

  /// Exports all local tables + settings as a portable JSON snapshot so
  /// Local-Only users can back up or transfer between Android and Windows.
  String exportFullBackupJson() {
    const tables = [
      'series',
      'items',
      'wishlist_links',
      'price_history',
      'notifications',
      'tags',
      'item_tags',
      'app_settings',
    ];
    final payload = <String, Object?>{
      'format': 'my_lib_backup_v1',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': {
        for (final t in tables)
          t: _db.select('SELECT * FROM $t').map(_rowToMap).toList(),
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Restores a JSON backup exported by [exportFullBackupJson].
  /// Returns the total number of restored rows across all tables.
  int importBackupJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format backup JSON tidak valid.');
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const FormatException('Field "tables" tidak ditemukan pada backup.');
    }
    const allowedOrder = [
      'series',
      'items',
      'wishlist_links',
      'price_history',
      'notifications',
      'tags',
      'item_tags',
      'app_settings',
    ];
    var restored = 0;
    _db.execute('BEGIN TRANSACTION;');
    try {
      for (final table in allowedOrder) {
        final rows = rawTables[table];
        if (rows is! List) continue;
        for (final row in rows) {
          if (row is Map) {
            _upsertMap(table, Map<String, Object?>.from(row));
            restored++;
          }
        }
      }
      _db.execute('COMMIT;');
    } catch (_) {
      _db.execute('ROLLBACK;');
      rethrow;
    }
    return restored;
  }

  bool get isEmpty {
    final res = _db.select('SELECT COUNT(*) AS cnt FROM items');
    return ((res.first['cnt'] as int?) ?? 0) == 0;
  }
}

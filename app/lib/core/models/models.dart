import 'package:flutter/foundation.dart';

// ---------------------------------------------------------------------------
// Enums matching SQL CHECK constraints 1:1
// ---------------------------------------------------------------------------

enum SeriesItemType {
  bookSeries('book_series'),
  comic('comic'),
  manga('manga'),
  lightNovel('light_novel'),
  magazine('magazine'),
  other('other');

  const SeriesItemType(this.dbValue);
  final String dbValue;

  static SeriesItemType fromDb(String? value) {
    return SeriesItemType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => SeriesItemType.comic,
    );
  }
}

enum ItemCategory {
  book('book'),
  comic('comic'),
  manga('manga'),
  lightNovel('light_novel'),
  magazine('magazine'),
  other('other');

  const ItemCategory(this.dbValue);
  final String dbValue;

  bool get isComicLike =>
      this == ItemCategory.comic ||
      this == ItemCategory.manga ||
      this == ItemCategory.lightNovel;

  static ItemCategory fromDb(String? value) {
    return ItemCategory.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => ItemCategory.book,
    );
  }
}

enum MetadataSource {
  googleBooks('google_books'),
  openLibrary('open_library'),
  anilist('anilist'),
  jikan('jikan'),
  gramedia('gramedia'),
  manual('manual');

  const MetadataSource(this.dbValue);
  final String dbValue;

  static MetadataSource fromDb(String? value) {
    return MetadataSource.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => MetadataSource.manual,
    );
  }
}

enum OwnershipStatus {
  owned('owned'),
  wishlist('wishlist'),
  borrowed('borrowed'),
  lent('lent'),
  sold('sold');

  const OwnershipStatus(this.dbValue);
  final String dbValue;

  static OwnershipStatus fromDb(String? value) {
    return OwnershipStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => OwnershipStatus.owned,
    );
  }
}

enum ReadingStatus {
  unread('unread'),
  reading('reading'),
  completed('completed'),
  onHold('on_hold'),
  dropped('dropped');

  const ReadingStatus(this.dbValue);
  final String dbValue;

  static ReadingStatus fromDb(String? value) {
    return ReadingStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => ReadingStatus.unread,
    );
  }
}

enum StoreName {
  gramedia('gramedia'),
  tokopedia('tokopedia'),
  shopee('shopee'),
  periplus('periplus'),
  other('other');

  const StoreName(this.dbValue);
  final String dbValue;

  static StoreName fromDb(String? value) {
    return StoreName.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => StoreName.gramedia,
    );
  }
}

enum SyncStatus {
  pending('pending'),
  synced('synced'),
  error('error');

  const SyncStatus(this.dbValue);
  final String dbValue;

  static SyncStatus fromDb(String? value) {
    return SyncStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

enum SyncMode {
  localOnly('local_only'),
  supabase('supabase');

  const SyncMode(this.dbValue);
  final String dbValue;

  static SyncMode fromDb(String? value) {
    return SyncMode.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => SyncMode.localOnly,
    );
  }
}

enum ThemePreference {
  dark('dark'),
  light('light'),
  system('system');

  const ThemePreference(this.dbValue);
  final String dbValue;

  static ThemePreference fromDb(String? value) {
    return ThemePreference.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => ThemePreference.dark,
    );
  }
}

// ---------------------------------------------------------------------------
// Parsing helpers for SQLite (0/1) and Supabase (bool / numeric / ISO string)
// ---------------------------------------------------------------------------

DateTime? _parseDate(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value.toUtc();
  final raw = value.toString();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toUtc();
}

bool _parseBool(Object? value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value.toString().toLowerCase();
  return s == '1' || s == 'true';
}

double? _parseDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? _parseInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

String _iso(DateTime dt) => dt.toUtc().toIso8601String();

// ---------------------------------------------------------------------------
// 1. SeriesModel (table: series)
// ---------------------------------------------------------------------------

@immutable
class SeriesModel {
  const SeriesModel({
    required this.id,
    this.userId,
    required this.name,
    this.itemType = SeriesItemType.comic,
    this.publisher,
    this.totalVolumesKnown,
    this.coverUrl,
    this.localCoverPath,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String name;
  final SeriesItemType itemType;
  final String? publisher;
  final int? totalVolumesKnown;
  final String? coverUrl;
  final String? localCoverPath;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory SeriesModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toUtc();
    return SeriesModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      name: (map['name'] as String?) ?? '',
      itemType: SeriesItemType.fromDb(map['item_type'] as String?),
      publisher: map['publisher'] as String?,
      totalVolumesKnown: _parseInt(map['total_volumes_known']),
      coverUrl: map['cover_url'] as String?,
      localCoverPath: map['local_cover_path'] as String?,
      createdAt: _parseDate(map['created_at']) ?? now,
      updatedAt: _parseDate(map['updated_at']) ?? now,
      deletedAt: _parseDate(map['deleted_at']),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'item_type': itemType.dbValue,
        'publisher': publisher,
        'total_volumes_known': totalVolumesKnown,
        'cover_url': coverUrl,
        'local_cover_path': localCoverPath,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'name': name,
        'item_type': itemType.dbValue,
        'publisher': publisher,
        'total_volumes_known': totalVolumesKnown,
        'cover_url': coverUrl,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
      };

  SeriesModel copyWith({
    String? id,
    String? userId,
    String? name,
    SeriesItemType? itemType,
    String? publisher,
    int? totalVolumesKnown,
    String? coverUrl,
    String? localCoverPath,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
  }) {
    return SeriesModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      itemType: itemType ?? this.itemType,
      publisher: publisher ?? this.publisher,
      totalVolumesKnown: totalVolumesKnown ?? this.totalVolumesKnown,
      coverUrl: coverUrl ?? this.coverUrl,
      localCoverPath: localCoverPath ?? this.localCoverPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

// ---------------------------------------------------------------------------
// 2. ItemModel (table: items)
// ---------------------------------------------------------------------------

@immutable
class ItemModel {
  const ItemModel({
    required this.id,
    this.userId,
    this.seriesId,
    this.isbn13,
    this.isbn10,
    required this.title,
    this.subtitle,
    this.authors,
    this.publisher,
    this.category = ItemCategory.book,
    this.genre,
    this.volumeNumber,
    this.language = 'id',
    this.pageCount,
    this.publishYear,
    this.format,
    this.coverUrl,
    this.localCoverPath,
    this.synopsis,
    this.metadataSource = MetadataSource.manual,
    this.ownershipStatus = OwnershipStatus.owned,
    this.readingStatus = ReadingStatus.unread,
    this.currentPage = 0,
    this.quantity = 1,
    this.shelfLocation,
    this.condition,
    this.purchasePrice,
    this.purchaseDate,
    this.purchaseStore,
    this.rating,
    this.notes,
    this.startedAt,
    this.finishedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String? seriesId;
  final String? isbn13;
  final String? isbn10;
  final String title;
  final String? subtitle;
  final String? authors;
  final String? publisher;
  final ItemCategory category;
  final String? genre;
  final int? volumeNumber;
  final String? language;
  final int? pageCount;
  final int? publishYear;
  final String? format;
  final String? coverUrl;
  final String? localCoverPath;
  final String? synopsis;
  final MetadataSource metadataSource;
  final OwnershipStatus ownershipStatus;
  final ReadingStatus readingStatus;
  final int currentPage;
  final int quantity;
  final String? shelfLocation;
  final String? condition;
  final double? purchasePrice;
  final String? purchaseDate;
  final String? purchaseStore;
  final int? rating;
  final String? notes;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  double get readingProgress {
    if (readingStatus == ReadingStatus.completed) return 1.0;
    if (pageCount == null || pageCount! <= 0) return 0.0;
    return (currentPage / pageCount!).clamp(0.0, 1.0);
  }

  int get readingPercent => (readingProgress * 100).round();

  factory ItemModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toUtc();
    return ItemModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      seriesId: map['series_id'] as String?,
      isbn13: map['isbn_13'] as String?,
      isbn10: map['isbn_10'] as String?,
      title: (map['title'] as String?) ?? '',
      subtitle: map['subtitle'] as String?,
      authors: map['authors'] as String?,
      publisher: map['publisher'] as String?,
      category: ItemCategory.fromDb(map['category'] as String?),
      genre: map['genre'] as String?,
      volumeNumber: _parseInt(map['volume_number']),
      language: (map['language'] as String?) ?? 'id',
      pageCount: _parseInt(map['page_count']),
      publishYear: _parseInt(map['publish_year']),
      format: map['format'] as String?,
      coverUrl: map['cover_url'] as String?,
      localCoverPath: map['local_cover_path'] as String?,
      synopsis: map['synopsis'] as String?,
      metadataSource: MetadataSource.fromDb(map['metadata_source'] as String?),
      ownershipStatus:
          OwnershipStatus.fromDb(map['ownership_status'] as String?),
      readingStatus: ReadingStatus.fromDb(map['reading_status'] as String?),
      currentPage: _parseInt(map['current_page']) ?? 0,
      quantity: _parseInt(map['quantity']) ?? 1,
      shelfLocation: map['shelf_location'] as String?,
      condition: map['condition'] as String?,
      purchasePrice: _parseDouble(map['purchase_price']),
      purchaseDate: map['purchase_date'] as String?,
      purchaseStore: map['purchase_store'] as String?,
      rating: _parseInt(map['rating']),
      notes: map['notes'] as String?,
      startedAt: _parseDate(map['started_at']),
      finishedAt: _parseDate(map['finished_at']),
      createdAt: _parseDate(map['created_at']) ?? now,
      updatedAt: _parseDate(map['updated_at']) ?? now,
      deletedAt: _parseDate(map['deleted_at']),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'series_id': seriesId,
        'isbn_13': isbn13,
        'isbn_10': isbn10,
        'title': title,
        'subtitle': subtitle,
        'authors': authors,
        'publisher': publisher,
        'category': category.dbValue,
        'genre': genre,
        'volume_number': volumeNumber,
        'language': language,
        'page_count': pageCount,
        'publish_year': publishYear,
        'format': format,
        'cover_url': coverUrl,
        'local_cover_path': localCoverPath,
        'synopsis': synopsis,
        'metadata_source': metadataSource.dbValue,
        'ownership_status': ownershipStatus.dbValue,
        'reading_status': readingStatus.dbValue,
        'current_page': currentPage,
        'quantity': quantity,
        'shelf_location': shelfLocation,
        'condition': condition,
        'purchase_price': purchasePrice,
        'purchase_date': purchaseDate,
        'purchase_store': purchaseStore,
        'rating': rating,
        'notes': notes,
        'started_at': startedAt != null ? _iso(startedAt!) : null,
        'finished_at': finishedAt != null ? _iso(finishedAt!) : null,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'series_id': seriesId,
        'isbn_13': isbn13,
        'isbn_10': isbn10,
        'title': title,
        'subtitle': subtitle,
        'authors': authors,
        'publisher': publisher,
        'category': category.dbValue,
        'genre': genre,
        'volume_number': volumeNumber,
        'language': language,
        'page_count': pageCount,
        'publish_year': publishYear,
        'format': format,
        'cover_url': coverUrl,
        'synopsis': synopsis,
        'metadata_source': metadataSource.dbValue,
        'ownership_status': ownershipStatus.dbValue,
        'reading_status': readingStatus.dbValue,
        'current_page': currentPage,
        'quantity': quantity,
        'shelf_location': shelfLocation,
        'condition': condition,
        'purchase_price': purchasePrice,
        'purchase_date': purchaseDate,
        'purchase_store': purchaseStore,
        'rating': rating,
        'notes': notes,
        'started_at': startedAt != null ? _iso(startedAt!) : null,
        'finished_at': finishedAt != null ? _iso(finishedAt!) : null,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
      };

  ItemModel copyWith({
    String? id,
    String? userId,
    String? seriesId,
    bool clearSeriesId = false,
    String? isbn13,
    String? isbn10,
    String? title,
    String? subtitle,
    String? authors,
    String? publisher,
    ItemCategory? category,
    String? genre,
    int? volumeNumber,
    String? language,
    int? pageCount,
    int? publishYear,
    String? format,
    String? coverUrl,
    String? localCoverPath,
    String? synopsis,
    MetadataSource? metadataSource,
    OwnershipStatus? ownershipStatus,
    ReadingStatus? readingStatus,
    int? currentPage,
    int? quantity,
    String? shelfLocation,
    String? condition,
    double? purchasePrice,
    String? purchaseDate,
    String? purchaseStore,
    int? rating,
    String? notes,
    DateTime? startedAt,
    DateTime? finishedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
  }) {
    return ItemModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      seriesId: clearSeriesId ? null : (seriesId ?? this.seriesId),
      isbn13: isbn13 ?? this.isbn13,
      isbn10: isbn10 ?? this.isbn10,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      authors: authors ?? this.authors,
      publisher: publisher ?? this.publisher,
      category: category ?? this.category,
      genre: genre ?? this.genre,
      volumeNumber: volumeNumber ?? this.volumeNumber,
      language: language ?? this.language,
      pageCount: pageCount ?? this.pageCount,
      publishYear: publishYear ?? this.publishYear,
      format: format ?? this.format,
      coverUrl: coverUrl ?? this.coverUrl,
      localCoverPath: localCoverPath ?? this.localCoverPath,
      synopsis: synopsis ?? this.synopsis,
      metadataSource: metadataSource ?? this.metadataSource,
      ownershipStatus: ownershipStatus ?? this.ownershipStatus,
      readingStatus: readingStatus ?? this.readingStatus,
      currentPage: currentPage ?? this.currentPage,
      quantity: quantity ?? this.quantity,
      shelfLocation: shelfLocation ?? this.shelfLocation,
      condition: condition ?? this.condition,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      purchaseStore: purchaseStore ?? this.purchaseStore,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

// ---------------------------------------------------------------------------
// 3. WishlistLinkModel (table: wishlist_links)
// ---------------------------------------------------------------------------

@immutable
class WishlistLinkModel {
  const WishlistLinkModel({
    required this.id,
    this.userId,
    required this.itemId,
    this.storeName = StoreName.gramedia,
    required this.productUrl,
    this.gramediaSlug,
    this.searchQuery,
    this.targetPrice,
    this.currentPrice,
    this.originalPrice,
    this.discountPct = 0,
    this.isInStock = true,
    this.notifyEnabled = true,
    this.lastCheckedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String itemId;
  final StoreName storeName;
  final String productUrl;
  final String? gramediaSlug;
  final String? searchQuery;
  final double? targetPrice;
  final double? currentPrice;
  final double? originalPrice;
  final double discountPct;
  final bool isInStock;
  final bool notifyEnabled;
  final DateTime? lastCheckedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  bool get isBelowTarget =>
      targetPrice != null &&
      currentPrice != null &&
      currentPrice! <= targetPrice!;

  factory WishlistLinkModel.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toUtc();
    return WishlistLinkModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      itemId: map['item_id'] as String,
      storeName: StoreName.fromDb(map['store_name'] as String?),
      productUrl: (map['product_url'] as String?) ?? '',
      gramediaSlug: map['gramedia_slug'] as String?,
      searchQuery: map['search_query'] as String?,
      targetPrice: _parseDouble(map['target_price']),
      currentPrice: _parseDouble(map['current_price']),
      originalPrice: _parseDouble(map['original_price']),
      discountPct: _parseDouble(map['discount_pct']) ?? 0,
      isInStock: _parseBool(map['is_in_stock'], fallback: true),
      notifyEnabled: _parseBool(map['notify_enabled'], fallback: true),
      lastCheckedAt: _parseDate(map['last_checked_at']),
      createdAt: _parseDate(map['created_at']) ?? now,
      updatedAt: _parseDate(map['updated_at']) ?? now,
      deletedAt: _parseDate(map['deleted_at']),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'item_id': itemId,
        'store_name': storeName.dbValue,
        'product_url': productUrl,
        'gramedia_slug': gramediaSlug,
        'search_query': searchQuery,
        'target_price': targetPrice,
        'current_price': currentPrice,
        'original_price': originalPrice,
        'discount_pct': discountPct,
        'is_in_stock': isInStock ? 1 : 0,
        'notify_enabled': notifyEnabled ? 1 : 0,
        'last_checked_at': lastCheckedAt != null ? _iso(lastCheckedAt!) : null,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'item_id': itemId,
        'store_name': storeName.dbValue,
        'product_url': productUrl,
        'gramedia_slug': gramediaSlug,
        'search_query': searchQuery,
        'target_price': targetPrice,
        'current_price': currentPrice,
        'original_price': originalPrice,
        'discount_pct': discountPct,
        'is_in_stock': isInStock,
        'notify_enabled': notifyEnabled,
        'last_checked_at': lastCheckedAt != null ? _iso(lastCheckedAt!) : null,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
      };

  WishlistLinkModel copyWith({
    String? id,
    String? userId,
    String? itemId,
    StoreName? storeName,
    String? productUrl,
    String? gramediaSlug,
    String? searchQuery,
    double? targetPrice,
    double? currentPrice,
    double? originalPrice,
    double? discountPct,
    bool? isInStock,
    bool? notifyEnabled,
    DateTime? lastCheckedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    SyncStatus? syncStatus,
  }) {
    return WishlistLinkModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      storeName: storeName ?? this.storeName,
      productUrl: productUrl ?? this.productUrl,
      gramediaSlug: gramediaSlug ?? this.gramediaSlug,
      searchQuery: searchQuery ?? this.searchQuery,
      targetPrice: targetPrice ?? this.targetPrice,
      currentPrice: currentPrice ?? this.currentPrice,
      originalPrice: originalPrice ?? this.originalPrice,
      discountPct: discountPct ?? this.discountPct,
      isInStock: isInStock ?? this.isInStock,
      notifyEnabled: notifyEnabled ?? this.notifyEnabled,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

// ---------------------------------------------------------------------------
// 4. PriceHistoryPoint (table: price_history, append-only)
// ---------------------------------------------------------------------------

@immutable
class PriceHistoryPoint {
  const PriceHistoryPoint({
    required this.id,
    this.userId,
    required this.wishlistLinkId,
    required this.price,
    this.originalPrice,
    this.discountPct = 0,
    this.isInStock = true,
    required this.checkedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String wishlistLinkId;
  final double price;
  final double? originalPrice;
  final double discountPct;
  final bool isInStock;
  final DateTime checkedAt;
  final SyncStatus syncStatus;

  factory PriceHistoryPoint.fromMap(Map<String, Object?> map) {
    return PriceHistoryPoint(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      wishlistLinkId: map['wishlist_link_id'] as String,
      price: _parseDouble(map['price']) ?? 0,
      originalPrice: _parseDouble(map['original_price']),
      discountPct: _parseDouble(map['discount_pct']) ?? 0,
      isInStock: _parseBool(map['is_in_stock'], fallback: true),
      checkedAt: _parseDate(map['checked_at']) ?? DateTime.now().toUtc(),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'wishlist_link_id': wishlistLinkId,
        'price': price,
        'original_price': originalPrice,
        'discount_pct': discountPct,
        'is_in_stock': isInStock ? 1 : 0,
        'checked_at': _iso(checkedAt),
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'wishlist_link_id': wishlistLinkId,
        'price': price,
        'original_price': originalPrice,
        'discount_pct': discountPct,
        'is_in_stock': isInStock,
        'checked_at': _iso(checkedAt),
      };
}

// ---------------------------------------------------------------------------
// 5. AppNotification (table: notifications)
// ---------------------------------------------------------------------------

@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    this.userId,
    this.wishlistLinkId,
    required this.title,
    required this.message,
    this.oldPrice,
    this.newPrice,
    this.isRead = false,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String? wishlistLinkId;
  final String title;
  final String message;
  final double? oldPrice;
  final double? newPrice;
  final bool isRead;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  factory AppNotification.fromMap(Map<String, Object?> map) {
    final now = DateTime.now().toUtc();
    return AppNotification(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      wishlistLinkId: map['wishlist_link_id'] as String?,
      title: (map['title'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      oldPrice: _parseDouble(map['old_price']),
      newPrice: _parseDouble(map['new_price']),
      isRead: _parseBool(map['is_read']),
      createdAt: _parseDate(map['created_at']) ?? now,
      updatedAt: _parseDate(map['updated_at']) ?? now,
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'wishlist_link_id': wishlistLinkId,
        'title': title,
        'message': message,
        'old_price': oldPrice,
        'new_price': newPrice,
        'is_read': isRead ? 1 : 0,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'wishlist_link_id': wishlistLinkId,
        'title': title,
        'message': message,
        'old_price': oldPrice,
        'new_price': newPrice,
        'is_read': isRead,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
      };
}

// ---------------------------------------------------------------------------
// 6. Tags & ItemTags
// ---------------------------------------------------------------------------

@immutable
class TagModel {
  const TagModel({
    required this.id,
    this.userId,
    required this.name,
    this.color = '#165B4C',
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String? userId;
  final String name;
  final String color;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory TagModel.fromMap(Map<String, Object?> map) {
    return TagModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      name: (map['name'] as String?) ?? '',
      color: (map['color'] as String?) ?? '#165B4C',
      updatedAt: _parseDate(map['updated_at']) ?? DateTime.now().toUtc(),
      deletedAt: _parseDate(map['deleted_at']),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'color': color,
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap({required String ownerUserId}) => {
        'id': id,
        'user_id': ownerUserId,
        'name': name,
        'color': color,
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
      };
}

@immutable
class ItemTagModel {
  const ItemTagModel({
    required this.itemId,
    required this.tagId,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String itemId;
  final String tagId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;

  factory ItemTagModel.fromMap(Map<String, Object?> map) {
    return ItemTagModel(
      itemId: map['item_id'] as String,
      tagId: map['tag_id'] as String,
      updatedAt: _parseDate(map['updated_at']) ?? DateTime.now().toUtc(),
      deletedAt: _parseDate(map['deleted_at']),
      syncStatus: SyncStatus.fromDb(map['sync_status'] as String?),
    );
  }

  Map<String, Object?> toLocalMap() => {
        'item_id': itemId,
        'tag_id': tagId,
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
        'sync_status': syncStatus.dbValue,
      };

  Map<String, Object?> toRemoteMap() => {
        'item_id': itemId,
        'tag_id': tagId,
        'updated_at': _iso(updatedAt),
        'deleted_at': deletedAt != null ? _iso(deletedAt!) : null,
      };
}

// ---------------------------------------------------------------------------
// View models for grouped series, lookup results, promos, and stats
// ---------------------------------------------------------------------------

@immutable
class SeriesGroupSummary {
  const SeriesGroupSummary({
    required this.series,
    required this.volumes,
  });

  final SeriesModel series;
  final List<ItemModel> volumes;

  List<ItemModel> get ownedVolumes =>
      volumes.where((i) => i.ownershipStatus == OwnershipStatus.owned).toList();

  List<ItemModel> get readVolumes => ownedVolumes
      .where((i) => i.readingStatus == ReadingStatus.completed)
      .toList();

  int get ownedCount => ownedVolumes.length;

  int get readCount => readVolumes.length;

  int get totalKnown {
    final maxVol = volumes.fold<int>(
      0,
      (prev, item) =>
          (item.volumeNumber ?? 0) > prev ? (item.volumeNumber ?? 0) : prev,
    );
    return series.totalVolumesKnown ?? (maxVol > 0 ? maxVol : volumes.length);
  }

  int get missingCount {
    final diff = totalKnown - ownedCount;
    return diff > 0 ? diff : 0;
  }

  double get ownershipProgress =>
      totalKnown > 0 ? (ownedCount / totalKnown).clamp(0.0, 1.0) : 0.0;

  double get readProgress =>
      totalKnown > 0 ? (readCount / totalKnown).clamp(0.0, 1.0) : 0.0;

  String get cornerBadge {
    if (missingCount > 0 && missingCount <= 14) {
      return '$missingCount blg';
    }
    return '$ownedCount/$totalKnown';
  }
}

/// Union type representing either a grouped series card or a single volume item
/// in the Library Cover Wall.
@immutable
class LibraryEntry {
  const LibraryEntry._({this.seriesGroup, this.item});

  const LibraryEntry.series(SeriesGroupSummary group)
      : this._(seriesGroup: group);

  const LibraryEntry.single(ItemModel item) : this._(item: item);

  final SeriesGroupSummary? seriesGroup;
  final ItemModel? item;

  bool get isSeries => seriesGroup != null;
}

@immutable
class BookLookupResult {
  const BookLookupResult({
    required this.title,
    this.subtitle,
    this.authors,
    this.publisher,
    this.isbn13,
    this.isbn10,
    this.category = ItemCategory.book,
    this.genre,
    this.pageCount,
    this.publishYear,
    this.format,
    this.coverUrl,
    this.synopsis,
    this.metadataSource = MetadataSource.manual,
    this.gramediaPrice,
    this.gramediaOriginalPrice,
    this.gramediaDiscountPct,
    this.gramediaInStock,
    this.gramediaUrl,
    this.gramediaSlug,
    this.totalVolumesKnown,
  });

  final String title;
  final String? subtitle;
  final String? authors;
  final String? publisher;
  final String? isbn13;
  final String? isbn10;
  final ItemCategory category;
  final String? genre;
  final int? pageCount;
  final int? publishYear;
  final String? format;
  final String? coverUrl;
  final String? synopsis;
  final MetadataSource metadataSource;
  final double? gramediaPrice;
  final double? gramediaOriginalPrice;
  final double? gramediaDiscountPct;
  final bool? gramediaInStock;
  final String? gramediaUrl;
  final String? gramediaSlug;
  final int? totalVolumesKnown;
}

@immutable
class GramediaPromo {
  const GramediaPromo({
    required this.title,
    this.subtitle,
    this.period,
    this.badge,
    this.discountLabel,
    this.url,
    this.imageUrl,
    this.isFlashSale = false,
  });

  final String title;
  final String? subtitle;
  final String? period;
  final String? badge;
  final String? discountLabel;
  final String? url;
  final String? imageUrl;
  final bool isFlashSale;
}

@immutable
class CollectionStats {
  const CollectionStats({
    required this.totalOwned,
    required this.totalBooksOwned,
    required this.totalComicsOwned,
    required this.totalRead,
    required this.totalBooksRead,
    required this.totalComicsRead,
    required this.totalWishlist,
    required this.estimatedValue,
    required this.annualGoal,
    required this.topPublishers,
    required this.monthlyReadCounts,
  });

  final int totalOwned;
  final int totalBooksOwned;
  final int totalComicsOwned;
  final int totalRead;
  final int totalBooksRead;
  final int totalComicsRead;
  final int totalWishlist;
  final double estimatedValue;
  final int annualGoal;
  final List<MapEntry<String, int>> topPublishers;
  final List<int> monthlyReadCounts;

  double get readRatio =>
      totalOwned > 0 ? (totalRead / totalOwned).clamp(0.0, 1.0) : 0.0;

  double get goalProgress =>
      annualGoal > 0 ? (totalRead / annualGoal).clamp(0.0, 1.0) : 0.0;
}

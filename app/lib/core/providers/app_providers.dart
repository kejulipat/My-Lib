import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../db/local_database.dart';
import '../models/models.dart';
import '../services/book_lookup_service.dart';
import '../sync/sync_service.dart';

/// Overridden in `main.dart` after opening the persistent SQLite database.
final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  throw UnimplementedError('localDatabaseProvider must be overridden in main()');
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(ref.watch(localDatabaseProvider));
});

final bookLookupServiceProvider = Provider<BookLookupService>((ref) {
  return BookLookupService();
});

final coverCacheManagerProvider = Provider<CoverCacheManager>((ref) {
  return CoverCacheManager();
});

/// Bumped whenever local SQLite data mutates so reactive providers recompute.
final dataRevisionProvider = StateProvider<int>((ref) => 0);

final themePreferenceProvider =
    StateNotifierProvider<ThemePreferenceNotifier, ThemePreference>((ref) {
  final db = ref.watch(localDatabaseProvider);
  return ThemePreferenceNotifier(db);
});

class ThemePreferenceNotifier extends StateNotifier<ThemePreference> {
  ThemePreferenceNotifier(this._db)
      : super(ThemePreference.fromDb(_db.getSetting('theme_mode')));

  final LocalDatabase _db;

  void setTheme(ThemePreference pref) {
    state = pref;
    _db.setSetting('theme_mode', pref.dbValue);
  }
}

final groupSeriesProvider = StateNotifierProvider<BoolSettingNotifier, bool>((ref) {
  return BoolSettingNotifier(
    ref.watch(localDatabaseProvider),
    key: 'group_series',
    defaultValue: true,
  );
});

final autoPromoCheckProvider =
    StateNotifierProvider<BoolSettingNotifier, bool>((ref) {
  return BoolSettingNotifier(
    ref.watch(localDatabaseProvider),
    key: 'auto_promo_check',
    defaultValue: true,
  );
});

final priceAlertEnabledProvider =
    StateNotifierProvider<BoolSettingNotifier, bool>((ref) {
  return BoolSettingNotifier(
    ref.watch(localDatabaseProvider),
    key: 'price_alert_enabled',
    defaultValue: true,
  );
});

class BoolSettingNotifier extends StateNotifier<bool> {
  BoolSettingNotifier(
    this._db, {
    required this.key,
    required bool defaultValue,
  }) : super((_db.getSetting(key) ?? defaultValue.toString()) == 'true');

  final LocalDatabase _db;
  final String key;

  void setValue(bool value) {
    state = value;
    _db.setSetting(key, value.toString());
  }
}

final syncModeProvider = StateNotifierProvider<SyncModeNotifier, SyncMode>((ref) {
  return SyncModeNotifier(ref.watch(localDatabaseProvider));
});

class SyncModeNotifier extends StateNotifier<SyncMode> {
  SyncModeNotifier(this._db)
      : super(SyncMode.fromDb(_db.getSetting('sync_mode')));

  final LocalDatabase _db;

  void setMode(SyncMode mode) {
    state = mode;
    _db.setSetting('sync_mode', mode.dbValue);
  }
}

final annualReadingGoalProvider = StateProvider<int>((ref) {
  final db = ref.watch(localDatabaseProvider);
  final raw = db.getSetting('annual_reading_goal');
  return int.tryParse(raw ?? '') ?? AppConfig.defaultAnnualReadingGoal;
});

final itemsProvider = Provider<List<ItemModel>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(localDatabaseProvider).getAllItems();
});

final seriesSummariesProvider = Provider<List<SeriesGroupSummary>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(localDatabaseProvider).getSeriesSummaries();
});

final wishlistLinksProvider = Provider<List<WishlistLinkModel>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(localDatabaseProvider).getAllWishlistLinks();
});

final notificationsProvider = Provider<List<AppNotification>>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(localDatabaseProvider).getNotifications();
});

final pendingSyncCountProvider = Provider<int>((ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(localDatabaseProvider).countPendingChanges();
});

final collectionStatsProvider = Provider<CollectionStats>((ref) {
  ref.watch(dataRevisionProvider);
  final goal = ref.watch(annualReadingGoalProvider);
  return ref.watch(localDatabaseProvider).computeStats(annualGoal: goal);
});

final gramediaPromosProvider = FutureProvider<List<GramediaPromo>>((ref) async {
  final enabled = ref.watch(autoPromoCheckProvider);
  if (!enabled) return const [];
  final service = ref.watch(bookLookupServiceProvider);
  final promos = await service.fetchGramediaPromos();
  final flash = await service.fetchGramediaFlashSale();
  return [...flash, ...promos];
});

final cacheSizeMbProvider = FutureProvider<double>((ref) async {
  return ref.watch(coverCacheManagerProvider).estimateCacheSizeMb();
});

/// Central mutation controller that writes to SQLite and bumps [dataRevisionProvider].
final appActionsProvider = Provider<AppActions>((ref) => AppActions(ref));

class AppActions {
  AppActions(this._ref);

  final Ref _ref;

  LocalDatabase get _db => _ref.read(localDatabaseProvider);

  void _refresh() {
    _ref.read(dataRevisionProvider.notifier).state++;
  }

  void saveItem(ItemModel item) {
    _db.upsertItem(item);
    _refresh();
  }

  void deleteItem(String itemId) {
    _db.softDeleteItem(itemId);
    _refresh();
  }

  void saveSeries(SeriesModel series) {
    _db.upsertSeries(series);
    _refresh();
  }

  void saveWishlistLink(WishlistLinkModel link) {
    _db.upsertWishlistLink(link);
    _refresh();
  }

  void incrementReadingProgress(ItemModel item, int deltaPages) {
    final total = item.pageCount ?? 0;
    final nextPage = total > 0
        ? (item.currentPage + deltaPages).clamp(0, total)
        : item.currentPage + deltaPages;
    final done = total > 0 && nextPage >= total;
    final now = DateTime.now().toUtc();
    _db.upsertItem(
      item.copyWith(
        currentPage: nextPage,
        readingStatus: done ? ReadingStatus.completed : ReadingStatus.reading,
        startedAt: item.startedAt ?? now,
        finishedAt: done ? now : item.finishedAt,
      ),
    );
    _refresh();
  }

  void markItemCompleted(ItemModel item) {
    final now = DateTime.now().toUtc();
    _db.upsertItem(
      item.copyWith(
        currentPage: item.pageCount ?? item.currentPage,
        readingStatus: ReadingStatus.completed,
        startedAt: item.startedAt ?? now,
        finishedAt: now,
      ),
    );
    _refresh();
  }

  void updateItemNotesAndRating(ItemModel item, {String? notes, int? rating}) {
    _db.upsertItem(item.copyWith(notes: notes, rating: rating));
    _refresh();
  }

  void toggleVolumeOwned({
    required SeriesModel series,
    required int volumeNumber,
    ItemModel? existing,
  }) {
    final now = DateTime.now().toUtc();
    if (existing != null) {
      final next = existing.ownershipStatus == OwnershipStatus.owned
          ? OwnershipStatus.wishlist
          : OwnershipStatus.owned;
      _db.upsertItem(existing.copyWith(ownershipStatus: next));
    } else {
      _db.upsertItem(
        ItemModel(
          id: LocalDatabase.generateId(),
          seriesId: series.id,
          title: '${series.name} Vol. $volumeNumber',
          publisher: series.publisher,
          category: series.itemType == SeriesItemType.bookSeries
              ? ItemCategory.book
              : ItemCategory.manga,
          volumeNumber: volumeNumber,
          pageCount: 192,
          ownershipStatus: OwnershipStatus.owned,
          readingStatus: ReadingStatus.unread,
          metadataSource: MetadataSource.manual,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    _refresh();
  }

  Future<SyncResult> syncNow() async {
    final result = await _ref.read(syncServiceProvider).syncNow();
    _refresh();
    return result;
  }

  void switchToLocalOnly() {
    _ref.read(syncServiceProvider).switchToLocalOnlyMode();
    _ref.read(syncModeProvider.notifier).setMode(SyncMode.localOnly);
    _refresh();
  }

  Future<SyncResult> switchToSupabase() async {
    final result = await _ref.read(syncServiceProvider).switchToSupabaseMode();
    if (!result.hasError) {
      _ref.read(syncModeProvider.notifier).setMode(SyncMode.supabase);
    }
    _refresh();
    return result;
  }

  Future<void> clearCoverCache() async {
    await _ref.read(coverCacheManagerProvider).clearCache();
    _ref.invalidate(cacheSizeMbProvider);
  }

  String exportCsv() => _db.exportItemsToCsv();

  String exportBackupJson() => _db.exportFullBackupJson();

  int importBackupJson(String rawJson) {
    final count = _db.importBackupJson(rawJson);
    _refresh();
    return count;
  }

  void setAnnualReadingGoal(int goal) {
    final safeGoal = goal < 1 ? 1 : goal;
    _db.setSetting('annual_reading_goal', safeGoal.toString());
    _ref.read(annualReadingGoalProvider.notifier).state = safeGoal;
  }

  /// Checks live Gramedia `/ai/search` prices directly from the device
  /// (works 100% in Local-Only mode without Supabase).
  Future<({int updated, int alerts})> refreshWishlistPrices() async {
    final lookup = _ref.read(bookLookupServiceProvider);
    final links = _db
        .getAllWishlistLinks()
        .where((l) => l.storeName == StoreName.gramedia)
        .toList();
    final itemsById = {for (final i in _db.getAllItems()) i.id: i};
    final now = DateTime.now().toUtc();
    var updated = 0;
    var alerts = 0;

    for (final link in links) {
      final query = (link.searchQuery ?? '').trim().isNotEmpty
          ? link.searchQuery!.trim()
          : (itemsById[link.itemId]?.title ?? '');
      if (query.isEmpty) continue;

      final results = await lookup.searchGramediaByTitle(query);
      if (results.isEmpty) continue;
      final match = results.first;
      final newPrice = match.gramediaPrice;
      if (newPrice == null || newPrice <= 0) continue;

      final oldPrice = link.currentPrice;
      _db.upsertWishlistLink(
        link.copyWith(
          currentPrice: newPrice,
          originalPrice: match.gramediaOriginalPrice ?? link.originalPrice,
          discountPct: match.gramediaDiscountPct,
          isInStock: match.gramediaInStock ?? true,
          productUrl: match.gramediaUrl ?? link.productUrl,
          gramediaSlug: match.gramediaSlug ?? link.gramediaSlug,
          lastCheckedAt: now,
        ),
      );
      _db.insertPriceHistory(
        PriceHistoryPoint(
          id: LocalDatabase.generateId(),
          wishlistLinkId: link.id,
          price: newPrice,
          originalPrice: match.gramediaOriginalPrice,
          discountPct: match.gramediaDiscountPct,
          isInStock: match.gramediaInStock ?? true,
          checkedAt: now,
        ),
      );
      updated++;

      if (link.notifyEnabled &&
          link.targetPrice != null &&
          newPrice <= link.targetPrice! &&
          (oldPrice == null || newPrice < oldPrice)) {
        final itemTitle = itemsById[link.itemId]?.title ?? query;
        _db.upsertNotification(
          AppNotification(
            id: LocalDatabase.generateId(),
            wishlistLinkId: link.id,
            title: 'Diskon Wishlist: $itemTitle',
            message:
                'Harga Gramedia turun ke Rp${newPrice.round()} (target Rp${link.targetPrice!.round()}).',
            oldPrice: oldPrice,
            newPrice: newPrice,
            createdAt: now,
            updatedAt: now,
          ),
        );
        alerts++;
      }
    }

    _ref.invalidate(gramediaPromosProvider);
    _refresh();
    return (updated: updated, alerts: alerts);
  }

  void markNotificationRead(String id) {
    _db.markNotificationRead(id);
    _refresh();
  }
}

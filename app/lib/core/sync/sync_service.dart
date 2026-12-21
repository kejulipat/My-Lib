import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../db/local_database.dart';
import '../models/models.dart';

@immutable
class SyncResult {
  const SyncResult({
    required this.pushed,
    required this.pulled,
    required this.syncedAt,
    this.error,
  });

  final int pushed;
  final int pulled;
  final DateTime syncedAt;
  final String? error;

  bool get hasError => error != null;
}

/// Two-way sync engine between local SQLite (`LocalDatabase`) and Supabase PostgreSQL.
///
/// Strategy:
/// - Push: rows with `sync_status = 'pending'` are upserted by `id`.
/// - Pull: rows with `updated_at > last_pulled_at` (or `checked_at` for
///   append-only `price_history`) are merged with Last-Write-Wins.
/// - Soft deletes (`deleted_at`) propagate deletions cleanly across Android & Windows.
class SyncService {
  SyncService(this._db);

  final LocalDatabase _db;

  static const List<String> _syncTables = [
    'series',
    'items',
    'wishlist_links',
    'price_history',
    'notifications',
    'tags',
    'item_tags',
  ];

  SupabaseClient? get _client {
    if (!AppConfig.isSupabaseConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  User? get currentUser => _client?.auth.currentUser;

  SyncMode get currentMode {
    final raw = _db.getSetting('sync_mode');
    return SyncMode.fromDb(raw);
  }

  bool get canSync =>
      AppConfig.isSupabaseConfigured &&
      currentMode == SyncMode.supabase &&
      currentUser != null;

  int get pendingCount => _db.countPendingChanges();

  DateTime? get lastSyncAt {
    final raw = _db.getSetting('last_sync_at');
    return raw != null ? DateTime.tryParse(raw)?.toUtc() : null;
  }

  void switchToLocalOnlyMode() {
    _db.setSetting('sync_mode', SyncMode.localOnly.dbValue);
  }

  Future<SyncResult> switchToSupabaseMode() async {
    final user = currentUser;
    if (user == null) {
      return SyncResult(
        pushed: 0,
        pulled: 0,
        syncedAt: DateTime.now().toUtc(),
        error: 'Masuk akun Supabase terlebih dahulu sebelum mengaktifkan sync.',
      );
    }
    _db.setSetting('sync_mode', SyncMode.supabase.dbValue);
    _db.assignUserIdForCloudSwitch(user.id);
    return syncNow();
  }

  Future<SyncResult> syncNow() async {
    final now = DateTime.now().toUtc();
    if (!AppConfig.isSupabaseConfigured) {
      return SyncResult(
        pushed: 0,
        pulled: 0,
        syncedAt: now,
        error: 'SUPABASE_URL / SUPABASE_ANON_KEY belum dikonfigurasi (--dart-define).',
      );
    }
    if (currentMode != SyncMode.supabase) {
      return SyncResult(
        pushed: 0,
        pulled: 0,
        syncedAt: now,
        error: 'Aplikasi sedang dalam mode Local-Only.',
      );
    }
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return SyncResult(
        pushed: 0,
        pulled: 0,
        syncedAt: now,
        error: 'Sesi login Supabase tidak ditemukan.',
      );
    }

    var pushed = 0;
    var pulled = 0;
    try {
      // 1. Push pending local changes
      for (final table in _syncTables) {
        final pending = _db.getPendingRows(table);
        for (final row in pending) {
          final payload = _toRemotePayload(table, row, user.id);
          if (table == 'item_tags') {
            await client
                .from(table)
                .upsert(payload, onConflict: 'item_id,tag_id');
            _db.markItemTagSynced(
              row['item_id'] as String,
              row['tag_id'] as String,
            );
          } else {
            await client.from(table).upsert(payload, onConflict: 'id');
            _db.markRowSynced(table, row['id'] as String);
          }
          pushed++;
        }
      }

      // 2. Pull delta changes (Last-Write-Wins)
      for (final table in _syncTables) {
        final timeCol = table == 'price_history' ? 'checked_at' : 'updated_at';
        final lastPulled = _db.getLastPulledAt(table);
        final query = client.from(table).select();
        final response = lastPulled != null
            ? await query.gt(timeCol, lastPulled)
            : await query;

        String maxTimestamp = lastPulled ?? '';
        for (final raw in response) {
          final remoteRow = Map<String, Object?>.from(raw);
          _db.applyRemoteRow(table, remoteRow);
          final ts = remoteRow[timeCol]?.toString() ?? '';
          if (ts.compareTo(maxTimestamp) > 0) {
            maxTimestamp = ts;
          }
          pulled++;
        }
        _db.setSyncState(
          table,
          lastPulledAt: maxTimestamp.isNotEmpty
              ? maxTimestamp
              : now.toIso8601String(),
        );
      }

      _db.setSetting('last_sync_at', now.toIso8601String());
      return SyncResult(pushed: pushed, pulled: pulled, syncedAt: now);
    } catch (e) {
      return SyncResult(
        pushed: pushed,
        pulled: pulled,
        syncedAt: now,
        error: 'Gagal sinkronisasi: $e',
      );
    }
  }

  Map<String, Object?> _toRemotePayload(
    String table,
    Map<String, Object?> localRow,
    String ownerUserId,
  ) {
    switch (table) {
      case 'series':
        return SeriesModel.fromMap(localRow)
            .toRemoteMap(ownerUserId: ownerUserId);
      case 'items':
        return ItemModel.fromMap(localRow)
            .toRemoteMap(ownerUserId: ownerUserId);
      case 'wishlist_links':
        return WishlistLinkModel.fromMap(localRow)
            .toRemoteMap(ownerUserId: ownerUserId);
      case 'price_history':
        return PriceHistoryPoint.fromMap(localRow)
            .toRemoteMap(ownerUserId: ownerUserId);
      case 'notifications':
        return AppNotification.fromMap(localRow)
            .toRemoteMap(ownerUserId: ownerUserId);
      case 'tags':
        return TagModel.fromMap(localRow).toRemoteMap(ownerUserId: ownerUserId);
      case 'item_tags':
        return ItemTagModel.fromMap(localRow).toRemoteMap();
      default:
        return localRow;
    }
  }
}

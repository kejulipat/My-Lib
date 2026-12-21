import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/db/local_database.dart';
import 'core/providers/app_providers.dart';
import 'shared/mock_seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Indonesian locale formatting for currency & dates.
  await initializeDateFormatting('id_ID', null);

  // Always open local SQLite first (Offline-First / Local-Only ready).
  final localDb = await LocalDatabase.open();
  seedInitialLibraryIfEmpty(localDb);

  // Initialize Supabase only when `--dart-define` credentials are provided.
  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        localDatabaseProvider.overrideWithValue(localDb),
      ],
      child: const MyLibApp(),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/models/models.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class MyLibApp extends ConsumerWidget {
  const MyLibApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themePref = ref.watch(themePreferenceProvider);

    ThemeMode mode;
    switch (themePref) {
      case ThemePreference.dark:
        mode = ThemeMode.dark;
        break;
      case ThemePreference.light:
        mode = ThemeMode.light;
        break;
      case ThemePreference.system:
        mode = ThemeMode.system;
        break;
    }

    return MaterialApp.router(
      title: 'My-Lib',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      routerConfig: router,
    );
  }
}

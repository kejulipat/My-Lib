import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class _NavDestination {
  const _NavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.path,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String path;
}

const _destinations = [
  _NavDestination(
    label: 'Beranda',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    path: '/',
  ),
  _NavDestination(
    label: 'Pustaka',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
    path: '/library',
  ),
  _NavDestination(
    label: 'Wishlist',
    icon: Icons.local_offer_outlined,
    activeIcon: Icons.local_offer_rounded,
    path: '/wishlist',
  ),
  _NavDestination(
    label: 'Statistik',
    icon: Icons.bar_chart_outlined,
    activeIcon: Icons.bar_chart_rounded,
    path: '/stats',
  ),
  _NavDestination(
    label: 'Setelan',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
    path: '/settings',
  ),
];

/// Adaptive shell matching Figma:
/// - Android / narrow (`<840px`): Bottom NavigationBar + quick Add/Scan FAB
/// - Windows / desktop (`>=840px`): Persistent 220px sidebar with stats badge
class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  final String currentLocation;
  final Widget child;

  int get _selectedIndex {
    if (currentLocation.startsWith('/library')) return 1;
    if (currentLocation.startsWith('/wishlist')) return 2;
    if (currentLocation.startsWith('/stats')) return 3;
    if (currentLocation.startsWith('/settings')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 840;
    final stats = ref.watch(collectionStatsProvider);
    final syncMode = ref.watch(syncModeProvider);
    final pending = ref.watch(pendingSyncCountProvider);

    if (isDesktop) {
      final p = context.palette;
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 220,
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(right: BorderSide(color: p.border)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: p.brand,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  Icons.auto_stories_rounded,
                                  size: 18,
                                  color: p.onBrand,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'My-Lib',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${stats.totalOwned} punya • ${stats.totalRead} dibaca',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: syncMode == SyncMode.supabase
                                            ? p.success
                                            : p.warning,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        syncMode == SyncMode.supabase
                                            ? 'Synced • $pending pending'
                                            : 'Local-Only • SQLite',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: p.textMuted,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: _destinations.length,
                        itemBuilder: (context, idx) {
                          final dest = _destinations[idx];
                          final active = _selectedIndex == idx;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Material(
                              color: active ? p.brandSoft : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => context.go(dest.path),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        active ? dest.activeIcon : dest.icon,
                                        size: 20,
                                        color: active ? p.brand : p.textMuted,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        dest.label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: active
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: active
                                              ? p.brand
                                              : p.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton.icon(
                            onPressed: () => context.push('/add'),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah Buku'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/scanner'),
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 18,
                            ),
                            label: const Text('Scan / ISBN'),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => context.push('/login'),
                            child: Text(
                              'Akun & Sync',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add'),
        tooltip: 'Tambah Buku / Scan ISBN',
        child: const Icon(Icons.add_rounded),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => context.go(_destinations[idx].path),
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.activeIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

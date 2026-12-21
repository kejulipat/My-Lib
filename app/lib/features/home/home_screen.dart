import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';
import '../../shared/widgets/cover_poster_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedFilter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = ref.watch(itemsProvider);
    final seriesSummaries = ref.watch(seriesSummariesProvider);
    final wishlistLinks = ref.watch(wishlistLinksProvider);
    final stats = ref.watch(collectionStatsProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    final heroItem = items.firstWhere(
      (i) => i.readingStatus == ReadingStatus.reading,
      orElse: () => items.firstWhere(
        (i) => i.ownershipStatus == OwnershipStatus.owned,
        orElse: () => ItemModel(
          id: 'empty',
          title: 'Mulai Koleksimu',
          authors: 'Scan ISBN atau tambah manual',
          createdAt: DateTime.now().toUtc(),
          updatedAt: DateTime.now().toUtc(),
        ),
      ),
    );

    final discountedLinks = wishlistLinks.where((l) => l.discountPct > 0).toList();
    final itemById = {for (final i in items) i.id: i};

    final filteredSeries = seriesSummaries.where((s) {
      if (_selectedFilter == 'Komik & Manga') {
        return s.series.itemType == SeriesItemType.comic ||
            s.series.itemType == SeriesItemType.manga;
      }
      if (_selectedFilter == 'Novel Seri') {
        return s.series.itemType == SeriesItemType.bookSeries ||
            s.series.itemType == SeriesItemType.lightNovel;
      }
      return true;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 28 : 16,
                16,
                isDesktop ? 28 : 16,
                100,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Compact App Bar
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isDesktop ? 'Beranda Koleksi' : 'My-Lib',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${stats.totalOwned} punya • ${stats.totalRead} dibaca • ${stats.totalWishlist} wishlist',
                              style: TextStyle(fontSize: 12.5, color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (!isDesktop)
                        IconButton.filledTonal(
                          onPressed: () => context.push('/scanner'),
                          tooltip: 'Scan Barcode ISBN',
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                        ),
                      const SizedBox(width: 6),
                      IconButton.outlined(
                        onPressed: () => context.go('/library'),
                        tooltip: 'Cari Koleksi',
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final label in [
                          'Semua',
                          'Komik & Manga',
                          'Novel Seri',
                          'Sedang Dibaca',
                          'Diskon',
                        ]) ...[
                          StatusChip(
                            label: label,
                            selected: _selectedFilter == label,
                            onTap: () => setState(() => _selectedFilter = label),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Hero Spotlight Card
                  _HeroSpotlightCard(
                    item: heroItem,
                    isDesktop: isDesktop,
                    onIncrement: heroItem.id == 'empty'
                        ? null
                        : () => ref
                            .read(appActionsProvider)
                            .incrementReadingProgress(heroItem, 10),
                    onDetail: heroItem.id == 'empty'
                        ? () => context.push('/add')
                        : () => context.push('/book/${heroItem.id}'),
                  ),
                  const SizedBox(height: 24),

                  // Rail 1: Seri Komik & Fantasi
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Seri Komik & Fantasi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: () => context.go('/library'),
                        child: Text(
                          'Lihat semua',
                          style: TextStyle(color: p.brand, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isDesktop)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.56,
                      ),
                      itemCount: filteredSeries.length,
                      itemBuilder: (context, idx) {
                        final s = filteredSeries[idx];
                        return CoverPosterCard(
                          title: s.series.name,
                          subtitle: '${s.ownedCount}/${s.totalKnown} vol',
                          coverUrl: s.series.coverUrl,
                          badgeText: s.cornerBadge,
                          badgeColor: s.missingCount > 0 ? p.discount : p.brand,
                          progress: s.readProgress,
                          secondaryProgress: s.ownershipProgress,
                          isStacked: true,
                          onTap: () => context.push('/series/${s.series.id}'),
                        );
                      },
                    )
                  else
                    SizedBox(
                      height: 215,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: filteredSeries.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (context, idx) {
                          final s = filteredSeries[idx];
                          return CoverPosterCard(
                            width: 112,
                            title: s.series.name,
                            subtitle: '${s.ownedCount}/${s.totalKnown} vol',
                            coverUrl: s.series.coverUrl,
                            badgeText: s.cornerBadge,
                            badgeColor:
                                s.missingCount > 0 ? p.discount : p.brand,
                            progress: s.readProgress,
                            secondaryProgress: s.ownershipProgress,
                            isStacked: true,
                            onTap: () => context.push('/series/${s.series.id}'),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 22),

                  // Rail 2: Lagi Diskon di Wishlist
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Lagi Diskon di Wishlist',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: () => context.go('/wishlist'),
                        child: Text(
                          'Buka Wishlist',
                          style: TextStyle(color: p.discount, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 124,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: discountedLinks.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, idx) {
                        final link = discountedLinks[idx];
                        final item = itemById[link.itemId];
                        if (item == null) return const SizedBox.shrink();
                        return _DiscountDealTile(
                          item: item,
                          link: link,
                          onTap: () => context.go('/wishlist'),
                        );
                      },
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSpotlightCard extends StatelessWidget {
  const _HeroSpotlightCard({
    required this.item,
    required this.isDesktop,
    required this.onIncrement,
    required this.onDetail,
  });

  final ItemModel item;
  final bool isDesktop;
  final VoidCallback? onIncrement;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.heroStart, p.heroEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: isDesktop ? 124 : 92,
            child: AspectRatio(
              aspectRatio: 0.68,
              child: CoverArt(
                title: item.title,
                subtitle: item.authors,
                coverUrl: item.coverUrl,
                borderRadius: 10,
              ),
            ),
          ),
          SizedBox(width: isDesktop ? 24 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'SEDANG DIBACA',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.coverTitle(
                    fontSize: isDesktop ? 24 : 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.authors ?? 'Tanpa penulis',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: item.readingProgress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    valueColor: AlwaysStoppedAnimation<Color>(p.brand),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.pageCount != null
                      ? 'Hal ${item.currentPage} / ${item.pageCount} (${item.readingPercent}%)'
                      : 'Progress ${item.readingPercent}%',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onIncrement != null)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0E3E34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        onPressed: onIncrement,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('+10 Hal'),
                      ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onPressed: onDetail,
                      child: const Text('Detail'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscountDealTile extends StatelessWidget {
  const _DiscountDealTile({
    required this.item,
    required this.link,
    required this.onTap,
  });

  final ItemModel item;
  final WishlistLinkModel link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 262,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 66,
              child: AspectRatio(
                aspectRatio: 0.68,
                child: CoverArt(
                  title: item.title,
                  coverUrl: item.coverUrl,
                  borderRadius: 8,
                  compact: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      DiscountBadge(percent: link.discountPct),
                      const SizedBox(width: 6),
                      Text(
                        storeLabel(link.storeName),
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatRupiah(link.currentPrice),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: p.discount,
                    ),
                  ),
                  if (link.originalPrice != null)
                    Text(
                      formatRupiah(link.originalPrice),
                      style: TextStyle(
                        fontSize: 11,
                        color: p.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

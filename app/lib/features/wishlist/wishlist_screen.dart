import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  String? _selectedLinkId;
  bool _checkingPrices = false;

  Future<void> _checkPricesNow() async {
    if (_checkingPrices) return;
    setState(() => _checkingPrices = true);
    try {
      final res = await ref.read(appActionsProvider).refreshWishlistPrices();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.alerts > 0
                ? '${res.updated} harga Gramedia diperbarui • ${res.alerts} masuk target!'
                : '${res.updated} harga Gramedia diperbarui (mode lokal).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal cek harga: $e')),
      );
    } finally {
      if (mounted) setState(() => _checkingPrices = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = ref.watch(itemsProvider);
    final links = ref.watch(wishlistLinksProvider);
    final db = ref.watch(localDatabaseProvider);
    final promosAsync = ref.watch(gramediaPromosProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    final itemById = {for (final i in items) i.id: i};
    final activeLink = links.isEmpty
        ? null
        : links.firstWhere(
            (l) => l.id == _selectedLinkId,
            orElse: () => links.first,
          );
    final history = activeLink == null
        ? const <PriceHistoryPoint>[]
        : db.getPriceHistory(activeLink.id);

    final banner = promosAsync.when(
      data: (promos) {
        final promo = promos.isNotEmpty
            ? promos.first
            : const GramediaPromo(
                title: 'Promo Komik & Novel Gramedia.com',
                subtitle: 'Endpoint live: gramedia.com/ai/promos & /ai/flash-sale',
                badge: 'GRAMEDIA LIVE',
                discountLabel: 's/d 30%',
              );
        return _PromoBanner(promo: promo);
      },
      loading: () => const _PromoBanner(
        promo: GramediaPromo(
          title: 'Memuat Promo Gramedia...',
          subtitle: 'Menghubungkan ke gramedia.com/ai/promos',
          badge: 'SYNC',
        ),
      ),
      error: (_, __) => const _PromoBanner(
        promo: GramediaPromo(
          title: 'Promo Gramedia (Mode Offline)',
          subtitle: 'Menampilkan data harga terakhir yang tersimpan di SQLite.',
          badge: 'OFFLINE',
        ),
      ),
    );

    final posterGrid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: links.length,
      itemBuilder: (context, idx) {
        final link = links[idx];
        final item = itemById[link.itemId];
        if (item == null) return const SizedBox.shrink();
        final selected = activeLink?.id == link.id;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _selectedLinkId = link.id),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? p.discount : p.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverArt(
                        title: item.title,
                        subtitle: storeLabel(link.storeName),
                        coverUrl: item.coverUrl,
                        borderRadius: 10,
                        compact: true,
                      ),
                      if (link.discountPct > 0)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: DiscountBadge(percent: link.discountPct),
                        ),
                      if (link.isBelowTarget)
                        Positioned(
                          bottom: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'DI BAWAH TARGET',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      formatRupiah(link.currentPrice),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: p.discount,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      storeLabel(link.storeName),
                      style: TextStyle(fontSize: 10.5, color: p.textMuted),
                    ),
                  ],
                ),
                if (link.originalPrice != null)
                  Text(
                    formatRupiah(link.originalPrice),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: p.textMuted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    final chartPanel = activeLink == null
        ? const SizedBox.shrink()
        : Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemById[activeLink.itemId]?.title ?? 'Riwayat Harga',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${storeLabel(activeLink.storeName)} • Target ${formatRupiah(activeLink.targetPrice)}',
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 210,
                  child: history.isEmpty
                      ? Center(
                          child: Text(
                            'Belum ada histori harga untuk tautan ini.',
                            style: TextStyle(color: p.textMuted, fontSize: 12.5),
                          ),
                        )
                      : _PriceHistoryChart(
                          points: history,
                          targetPrice: activeLink.targetPrice,
                        ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          final item = itemById[activeLink.itemId];
                          if (item != null) context.push('/book/${item.id}');
                        },
                        child: const Text('Detail Item'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _checkingPrices ? null : _checkPricesNow,
                        icon: _checkingPrices
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(_checkingPrices ? 'Mengecek...' : 'Cek Harga'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 28 : 16,
            16,
            isDesktop ? 28 : 16,
            100,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wishlist & Diskon',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        '${links.length} tautan toko dipantau otomatis',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  onPressed: _checkingPrices ? null : _checkPricesNow,
                  tooltip: 'Cek Harga & Promo Gramedia',
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            banner,
            const SizedBox(height: 18),
            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: posterGrid),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: chartPanel),
                ],
              )
            else ...[
              posterGrid,
              const SizedBox(height: 16),
              chartPanel,
            ],
          ],
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.promo});

  final GramediaPromo promo;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.discount, p.discount.withValues(alpha: 0.78)],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promo.badge ?? 'PROMO GRAMEDIA',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.9),
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  promo.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                if (promo.subtitle != null)
                  Text(
                    promo.subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.86),
                    ),
                  ),
              ],
            ),
          ),
          if (promo.discountLabel != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                promo.discountLabel!,
                style: TextStyle(
                  color: p.discount,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceHistoryChart extends StatelessWidget {
  const _PriceHistoryChart({
    required this.points,
    required this.targetPrice,
  });

  final List<PriceHistoryPoint> points;
  final double? targetPrice;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final spots = <FlSpot>[
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].price / 1000),
    ];
    final minY =
        (points.map((e) => e.price).reduce((a, b) => a < b ? a : b) / 1000) - 8;
    final maxY =
        (points.map((e) => e.price).reduce((a, b) => a > b ? a : b) / 1000) + 8;

    return LineChart(
      LineChartData(
        minY: minY < 0 ? 0 : minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: p.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, _) => Text(
                '${value.round()}k',
                style: TextStyle(fontSize: 10, color: p.textMuted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, _) {
                final idx = value.round();
                if (idx < 0 || idx >= points.length) return const SizedBox();
                return Text(
                  'Bln ${idx + 1}',
                  style: TextStyle(fontSize: 10, color: p.textMuted),
                );
              },
            ),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (targetPrice != null)
              HorizontalLine(
                y: targetPrice! / 1000,
                color: p.brand,
                strokeWidth: 1.4,
                dashArray: const [6, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: p.brand,
                  ),
                  labelResolver: (_) => 'Target',
                ),
              ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: p.discount,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: p.discount.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

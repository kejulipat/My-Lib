import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final stats = ref.watch(collectionStatsProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;
    const months = [
      'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'
    ];
    final maxMonthly = stats.monthlyReadCounts
        .fold<int>(4, (prev, v) => v > prev ? v : prev)
        .toDouble();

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
            Text(
              'Statistik Baca',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'Ringkasan koleksi dimiliki vs dibaca & estimasi nilai',
              style: TextStyle(fontSize: 12.5, color: p.textMuted),
            ),
            const SizedBox(height: 16),

            // Top KPI Cards
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: isDesktop ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: isDesktop ? 1.6 : 1.35,
              children: [
                StatPillCard(
                  label: 'Buku Dimiliki',
                  value: '${stats.totalBooksOwned}',
                  caption: '${stats.totalBooksRead} selesai dibaca',
                  icon: Icons.menu_book_rounded,
                ),
                StatPillCard(
                  label: 'Komik & Manga',
                  value: '${stats.totalComicsOwned}',
                  caption: '${stats.totalComicsRead} selesai dibaca',
                  icon: Icons.auto_stories_rounded,
                  accent: p.discount,
                ),
                StatPillCard(
                  label: 'Total Selesai',
                  value: '${stats.totalRead}',
                  caption: '${(stats.readRatio * 100).round()}% dari koleksi',
                  icon: Icons.check_circle_outline_rounded,
                  accent: p.success,
                ),
                StatPillCard(
                  label: 'Nilai Koleksi',
                  value: formatCompactRupiah(stats.estimatedValue),
                  caption: formatRupiah(stats.estimatedValue),
                  icon: Icons.account_balance_wallet_outlined,
                  accent: p.warning,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Target Baca 2026
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Target Baca 2026',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${stats.totalRead} / ${stats.annualGoal}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.brand,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: stats.goalProgress,
                      minHeight: 12,
                      backgroundColor: p.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation<Color>(p.brand),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(stats.goalProgress * 100).round()}% tercapai tahun ini • ${stats.totalWishlist} item masih di wishlist',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Chart + Publishers
            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _MonthlyBarChartCard(
                      counts: stats.monthlyReadCounts,
                      months: months,
                      maxY: maxMonthly + 2,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 4,
                    child: _TopPublishersCard(
                      publishers: stats.topPublishers,
                      totalOwned: stats.totalOwned,
                    ),
                  ),
                ],
              )
            else ...[
              _MonthlyBarChartCard(
                counts: stats.monthlyReadCounts,
                months: months,
                maxY: maxMonthly + 2,
              ),
              const SizedBox(height: 16),
              _TopPublishersCard(
                publishers: stats.topPublishers,
                totalOwned: stats.totalOwned,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthlyBarChartCard extends StatelessWidget {
  const _MonthlyBarChartCard({
    required this.counts,
    required this.months,
    required this.maxY,
  });

  final List<int> counts;
  final List<String> months;
  final double maxY;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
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
            'Grafik Baca Bulanan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: p.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, _) => Text(
                        val.round().toString(),
                        style: TextStyle(fontSize: 10, color: p.textMuted),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.round();
                        if (idx < 0 || idx >= months.length) {
                          return const SizedBox();
                        }
                        return Text(
                          months[idx],
                          style: TextStyle(fontSize: 11, color: p.textMuted),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < counts.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: counts[i].toDouble(),
                          color: i == DateTime.now().month - 1
                              ? p.discount
                              : p.brand,
                          width: 14,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopPublishersCard extends StatelessWidget {
  const _TopPublishersCard({
    required this.publishers,
    required this.totalOwned,
  });

  final List<MapEntry<String, int>> publishers;
  final int totalOwned;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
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
            'Top Penerbit',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (publishers.isEmpty)
            Text(
              'Belum ada data penerbit.',
              style: TextStyle(color: p.textMuted, fontSize: 12.5),
            )
          else
            for (final entry in publishers) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${entry.value} vol',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: totalOwned > 0
                      ? (entry.value / totalOwned).clamp(0.0, 1.0)
                      : 0,
                  minHeight: 6,
                  backgroundColor: p.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation<Color>(p.brand),
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

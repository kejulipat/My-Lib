import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';

class SeriesDetailScreen extends ConsumerStatefulWidget {
  const SeriesDetailScreen({super.key, required this.seriesId});

  final String seriesId;

  @override
  ConsumerState<SeriesDetailScreen> createState() => _SeriesDetailScreenState();
}

class _SeriesDetailScreenState extends ConsumerState<SeriesDetailScreen> {
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final summaries = ref.watch(seriesSummariesProvider);
    final summary = summaries.cast<SeriesGroupSummary?>().firstWhere(
          (s) => s?.series.id == widget.seriesId,
          orElse: () => null,
        );

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Seri')),
        body: const Center(child: Text('Seri tidak ditemukan.')),
      );
    }

    final volumeMap = <int, ItemModel>{
      for (final v in summary.volumes)
        if (v.volumeNumber != null) v.volumeNumber!: v,
    };

    // Show interactive volume matrix for first 24 volumes (or max known up to 108).
    final maxMatrix = summary.totalKnown.clamp(12, 36);
    final displayNums = <int>[
      for (var i = 1; i <= maxMatrix; i++) i,
      for (final k in volumeMap.keys)
        if (k > maxMatrix) k,
    ]..sort();

    final filteredNums = displayNums.where((num) {
      final item = volumeMap[num];
      final owned = item != null && item.ownershipStatus == OwnershipStatus.owned;
      if (_filter == 'Punya') return owned;
      if (_filter == 'Bolong') return !owned;
      return true;
    }).toList();

    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      appBar: AppBar(
        title: Text(summary.series.name),
        actions: [
          IconButton(
            onPressed: () => context.push('/add'),
            tooltip: 'Tambah Volume',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          isDesktop ? 28 : 16,
          8,
          isDesktop ? 28 : 16,
          40,
        ),
        children: [
          // Header gradient
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  p.discount.withValues(alpha: context.isDark ? 0.34 : 0.16),
                  p.surface,
                ],
              ),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 88,
                      child: AspectRatio(
                        aspectRatio: 0.68,
                        child: CoverArt(
                          title: summary.series.name,
                          subtitle: summary.series.publisher,
                          coverUrl: summary.series.coverUrl,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.series.name,
                            style: AppTheme.coverTitle(
                              fontSize: 22,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            summary.series.publisher ?? 'Penerbit belum diisi',
                            style: TextStyle(fontSize: 12.5, color: p.textMuted),
                          ),
                          const SizedBox(height: 12),
                          _DualProgressBar(
                            label: 'Kepemilikan',
                            valueText:
                                '${summary.ownedCount}/${summary.totalKnown} vol',
                            progress: summary.ownershipProgress,
                            color: p.brand,
                          ),
                          const SizedBox(height: 10),
                          _DualProgressBar(
                            label: 'Sudah Dibaca',
                            valueText:
                                '${summary.readCount}/${summary.totalKnown} vol',
                            progress: summary.readProgress,
                            color: p.success,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Filter Chips
          Row(
            children: [
              for (final label in ['Semua', 'Punya', 'Bolong']) ...[
                StatusChip(
                  label: label,
                  selected: _filter == label,
                  onTap: () => setState(() => _filter = label),
                ),
                const SizedBox(width: 8),
              ],
              const Spacer(),
              Text(
                'Ketuk nomor utk ubah status',
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Interactive Volume Matrix
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isDesktop ? 10 : 6,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.0,
            ),
            itemCount: filteredNums.length,
            itemBuilder: (context, idx) {
              final volNum = filteredNums[idx];
              final item = volumeMap[volNum];
              final owned =
                  item != null && item.ownershipStatus == OwnershipStatus.owned;
              final completed =
                  owned && item.readingStatus == ReadingStatus.completed;

              Color bg = p.surface;
              Color border = p.discount.withValues(alpha: 0.65);
              Color textColor = p.discount;
              if (completed) {
                bg = p.brand;
                border = p.brand;
                textColor = p.onBrand;
              } else if (owned) {
                bg = p.brandSoft;
                border = p.brand;
                textColor = p.brand;
              }

              return Material(
                color: bg,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    if (item != null) {
                      context.push('/book/${item.id}');
                    } else {
                      ref.read(appActionsProvider).toggleVolumeOwned(
                            series: summary.series,
                            volumeNumber: volNum,
                          );
                    }
                  },
                  onLongPress: () =>
                      ref.read(appActionsProvider).toggleVolumeOwned(
                            series: summary.series,
                            volumeNumber: volNum,
                            existing: item,
                          ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: border,
                        width: completed ? 1.5 : 1.1,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$volNum',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: textColor,
                            ),
                          ),
                          if (!owned)
                            Text(
                              '+',
                              style: TextStyle(
                                fontSize: 9,
                                color: p.discount,
                                fontWeight: FontWeight.w700,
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
          const SizedBox(height: 18),

          // Quick List of owned volumes
          Text(
            'Daftar Volume Dimiliki (${summary.volumes.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final vol in summary.volumes)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: ListTile(
                onTap: () => context.push('/book/${vol.id}'),
                leading: CircleAvatar(
                  backgroundColor: vol.readingStatus == ReadingStatus.completed
                      ? p.brand
                      : p.brandSoft,
                  foregroundColor: vol.readingStatus == ReadingStatus.completed
                      ? p.onBrand
                      : p.brand,
                  child: Text(
                    '${vol.volumeNumber ?? '-'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                title: Text(
                  vol.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  '${readingStatusLabel(vol.readingStatus)} • ${vol.shelfLocation ?? 'Rak belum diatur'}',
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
                trailing: Text(
                  '${vol.readingPercent}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: p.brand,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DualProgressBar extends StatelessWidget {
  const _DualProgressBar({
    required this.label,
    required this.valueText,
    required this.progress,
    required this.color,
  });

  final String label;
  final String valueText;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 11.5, color: p.textMuted)),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: p.surfaceAlt,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_poster_card.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  ItemCategory? _category;
  bool _tableMode = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final db = ref.watch(localDatabaseProvider);
    ref.watch(dataRevisionProvider);
    final groupSeries = ref.watch(groupSeriesProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    // Searching automatically un-groups series to show individual volumes.
    final isSearching = _query.trim().isNotEmpty;
    final entries = db.buildLibraryEntries(
      groupSeries: groupSeries,
      searchQuery: _query,
      category: _category,
    );

    final cols = isDesktop ? 6 : 3;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 28 : 14,
            16,
            isDesktop ? 28 : 14,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pustaka Koleksi',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          isSearching
                              ? '${entries.length} hasil per volume (auto-ungroup)'
                              : '${entries.length} entri • Seri: ${groupSeries ? 'ON' : 'OFF'} • ${cols}×',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (isDesktop) ...[
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          icon: Icon(Icons.grid_view_rounded, size: 16),
                          label: Text('Cover'),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: Icon(Icons.table_rows_rounded, size: 16),
                          label: Text('Tabel'),
                        ),
                      ],
                      selected: {_tableMode},
                      onSelectionChanged: (val) =>
                          setState(() => _tableMode = val.first),
                    ),
                    const SizedBox(width: 10),
                  ],
                  FilterChip(
                    selected: groupSeries && !isSearching,
                    onSelected: isSearching
                        ? null
                        : (v) =>
                            ref.read(groupSeriesProvider.notifier).setValue(v),
                    avatar: Icon(
                      Icons.layers_rounded,
                      size: 16,
                      color: groupSeries ? p.brand : p.textMuted,
                    ),
                    label: Text('Seri: ${groupSeries ? 'ON' : 'OFF'}'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search bar
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari judul, penulis, ISBN, atau "Naruto 42"...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 10),

              // Category filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StatusChip(
                      label: 'Semua',
                      selected: _category == null,
                      onTap: () => setState(() => _category = null),
                    ),
                    const SizedBox(width: 8),
                    for (final cat in [
                      ItemCategory.book,
                      ItemCategory.manga,
                      ItemCategory.comic,
                      ItemCategory.lightNovel,
                    ]) ...[
                      StatusChip(
                        label: categoryLabel(cat),
                        selected: _category == cat,
                        onTap: () => setState(
                          () => _category = _category == cat ? null : cat,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: p.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Koleksi tidak ditemukan',
                              style: TextStyle(color: p.textMuted),
                            ),
                          ],
                        ),
                      )
                    : (isDesktop && _tableMode)
                        ? _LibraryTable(entries: entries)
                        : GridView.builder(
                            padding: const EdgeInsets.only(bottom: 100),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: isDesktop ? 16 : 10,
                              mainAxisSpacing: isDesktop ? 18 : 14,
                              childAspectRatio: isDesktop ? 0.56 : 0.53,
                            ),
                            itemCount: entries.length,
                            itemBuilder: (context, idx) {
                              final entry = entries[idx];
                              if (entry.isSeries) {
                                final g = entry.seriesGroup!;
                                return CoverPosterCard(
                                  title: g.series.name,
                                  subtitle: '${g.ownedCount}/${g.totalKnown} vol',
                                  coverUrl: g.series.coverUrl,
                                  badgeText: g.cornerBadge,
                                  badgeColor:
                                      g.missingCount > 0 ? p.discount : p.brand,
                                  progress: g.readProgress,
                                  secondaryProgress: g.ownershipProgress,
                                  isStacked: true,
                                  compact: !isDesktop,
                                  onTap: () =>
                                      context.push('/series/${g.series.id}'),
                                );
                              }

                              final item = entry.item!;
                              String badge;
                              Color badgeColor = p.brand;
                              if (item.ownershipStatus ==
                                  OwnershipStatus.wishlist) {
                                badge = 'WISH';
                                badgeColor = p.discount;
                              } else if (item.readingStatus ==
                                  ReadingStatus.completed) {
                                badge = '100%';
                                badgeColor = p.success;
                              } else if (item.readingStatus ==
                                  ReadingStatus.reading) {
                                badge = '${item.readingPercent}%';
                                badgeColor = p.brand;
                              } else {
                                badge = 'TBR';
                                badgeColor = p.textMuted;
                              }

                              return CoverPosterCard(
                                title: item.title,
                                subtitle: item.authors ?? item.publisher,
                                coverUrl: item.coverUrl,
                                badgeText: badge,
                                badgeColor: badgeColor,
                                progress: item.readingProgress,
                                compact: !isDesktop,
                                onTap: () => context.push('/book/${item.id}'),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryTable extends StatelessWidget {
  const _LibraryTable({required this.entries});

  final List<LibraryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 40),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(p.surfaceAlt),
          columns: const [
            DataColumn(label: Text('Judul / Seri')),
            DataColumn(label: Text('Kategori')),
            DataColumn(label: Text('Penerbit')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Progres')),
          ],
          rows: [
            for (final entry in entries)
              if (entry.isSeries)
                DataRow(
                  onSelectChanged: (_) =>
                      context.push('/series/${entry.seriesGroup!.series.id}'),
                  cells: [
                    DataCell(
                      Text(
                        entry.seriesGroup!.series.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const DataCell(Text('Seri')),
                    DataCell(Text(entry.seriesGroup!.series.publisher ?? '-')),
                    DataCell(
                      Text('${entry.seriesGroup!.missingCount} bolong'),
                    ),
                    DataCell(
                      Text(
                        '${entry.seriesGroup!.ownedCount}/${entry.seriesGroup!.totalKnown} vol',
                      ),
                    ),
                  ],
                )
              else
                DataRow(
                  onSelectChanged: (_) =>
                      context.push('/book/${entry.item!.id}'),
                  cells: [
                    DataCell(
                      Text(
                        entry.item!.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text(categoryLabel(entry.item!.category))),
                    DataCell(Text(entry.item!.publisher ?? '-')),
                    DataCell(
                      Text(readingStatusLabel(entry.item!.readingStatus)),
                    ),
                    DataCell(Text('${entry.item!.readingPercent}%')),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}

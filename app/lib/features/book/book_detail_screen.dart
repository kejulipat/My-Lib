import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  final _notesCtrl = TextEditingController();
  bool _notesLoaded = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = ref.watch(itemsProvider);
    final item = items.cast<ItemModel?>().firstWhere(
          (i) => i?.id == widget.bookId,
          orElse: () => null,
        );

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Buku')),
        body: const Center(child: Text('Item tidak ditemukan.')),
      );
    }

    if (!_notesLoaded) {
      _notesCtrl.text = item.notes ?? '';
      _notesLoaded = true;
    }

    final db = ref.watch(localDatabaseProvider);
    final storeLinks = db.getWishlistLinksForItem(item.id);
    final gradient = coverGradientFor(item.title);
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 290,
            pinned: true,
            backgroundColor: gradient.last,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: 'Hapus Item',
                onPressed: () {
                  ref.read(appActionsProvider).deleteItem(item.id);
                  context.pop();
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      gradient.first,
                      gradient.last,
                      p.background,
                    ],
                    stops: const [0.0, 0.72, 1.0],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isDesktop ? 32 : 18,
                      56,
                      isDesktop ? 32 : 18,
                      16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 112,
                          child: AspectRatio(
                            aspectRatio: 0.68,
                            child: CoverArt(
                              title: item.title,
                              subtitle: item.authors,
                              coverUrl: item.coverUrl,
                              borderRadius: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${categoryLabel(item.category)} • ${ownershipLabel(item.ownershipStatus)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.coverTitle(
                                  fontSize: 21,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.authors ?? 'Tanpa penulis',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.86),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  for (var s = 1; s <= 5; s++)
                                    Icon(
                                      s <= (item.rating ?? 0)
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 16,
                                      color: const Color(0xFFF6C24C),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 32 : 16,
              16,
              isDesktop ? 32 : 16,
              48,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Metadata strip
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetaPill(label: 'Penerbit', value: item.publisher ?? '-'),
                    _MetaPill(
                      label: 'Halaman',
                      value: '${item.pageCount ?? '-'} hal',
                    ),
                    _MetaPill(
                      label: 'Rak',
                      value: item.shelfLocation ?? '-',
                    ),
                    _MetaPill(
                      label: 'Harga Beli',
                      value: formatRupiah(item.purchasePrice),
                    ),
                    if (item.isbn13 != null)
                      _MetaPill(label: 'ISBN-13', value: item.isbn13!),
                  ],
                ),
                const SizedBox(height: 18),

                // Reading progress controls
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progres Bacaan',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            readingStatusLabel(item.readingStatus),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.brand,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: item.readingProgress,
                          minHeight: 8,
                          backgroundColor: p.surfaceAlt,
                          valueColor: AlwaysStoppedAnimation<Color>(p.brand),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.pageCount != null
                            ? '${item.currentPage} dari ${item.pageCount} halaman (${item.readingPercent}%)'
                            : '${item.currentPage} halaman dibaca',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: () => ref
                                .read(appActionsProvider)
                                .incrementReadingProgress(item, 10),
                            child: const Text('+10 hal'),
                          ),
                          FilledButton.tonal(
                            onPressed: () => ref
                                .read(appActionsProvider)
                                .incrementReadingProgress(item, 25),
                            child: const Text('+25 hal'),
                          ),
                          FilledButton.icon(
                            onPressed: () => ref
                                .read(appActionsProvider)
                                .markItemCompleted(item),
                            icon: const Icon(Icons.check_circle_outline, size: 18),
                            label: const Text('Selesai'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (item.synopsis != null && item.synopsis!.isNotEmpty) ...[
                  Text('Sinopsis', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    item.synopsis!,
                    style: TextStyle(color: p.textMuted, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                ],

                // Notes
                Text(
                  'Catatan & Ulasan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Tulis kutipan favorit atau catatan pribadi...',
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(appActionsProvider).updateItemNotesAndRating(
                            item,
                            notes: _notesCtrl.text.trim(),
                            rating: item.rating,
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Catatan tersimpan di SQLite lokal.')),
                      );
                    },
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Simpan Catatan'),
                  ),
                ),
                const SizedBox(height: 18),

                // Store price comparison links
                Text(
                  'Perbandingan Harga Toko',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (storeLinks.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.storefront_outlined, color: p.textMuted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Belum ada tautan harga. Gunakan Gramedia /ai/search di menu Tambah atau Wishlist.',
                            style: TextStyle(fontSize: 12.5, color: p.textMuted),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final link in storeLinks)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_offer_outlined,
                            color: link.discountPct > 0 ? p.discount : p.brand,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  storeLabel(link.storeName),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  link.isInStock ? 'Stok tersedia' : 'Stok habis',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (link.discountPct > 0) ...[
                            DiscountBadge(percent: link.discountPct),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            formatRupiah(link.currentPrice),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 10.5, color: p.textMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

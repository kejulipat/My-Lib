import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/local_database.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';

class AddBookScreen extends ConsumerStatefulWidget {
  const AddBookScreen({super.key});

  @override
  ConsumerState<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends ConsumerState<AddBookScreen> {
  bool _manualMode = false;
  bool _searching = false;
  String? _searchStatus;
  List<BookLookupResult> _lookupResults = const [];

  final _searchCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _authorsCtrl = TextEditingController();
  final _publisherCtrl = TextEditingController();
  final _isbnCtrl = TextEditingController();
  final _pagesCtrl = TextEditingController();
  final _volumeCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _coverUrlCtrl = TextEditingController();
  final _shelfCtrl = TextEditingController();
  final _synopsisCtrl = TextEditingController();

  ItemCategory _category = ItemCategory.book;
  OwnershipStatus _ownership = OwnershipStatus.owned;
  ReadingStatus _reading = ReadingStatus.unread;
  MetadataSource _source = MetadataSource.manual;
  String? _selectedSeriesId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _titleCtrl.dispose();
    _authorsCtrl.dispose();
    _publisherCtrl.dispose();
    _isbnCtrl.dispose();
    _pagesCtrl.dispose();
    _volumeCtrl.dispose();
    _priceCtrl.dispose();
    _coverUrlCtrl.dispose();
    _shelfCtrl.dispose();
    _synopsisCtrl.dispose();
    super.dispose();
  }

  Future<void> _runLookup() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _searching = true;
      _searchStatus = 'Mencari di Google Books → Open Library → AniList → Gramedia...';
    });

    final service = ref.read(bookLookupServiceProvider);
    final results = await service.searchByTitle(
      query,
      categoryHint: _category,
    );

    if (!mounted) return;
    setState(() {
      _searching = false;
      _lookupResults = results;
      _searchStatus = results.isEmpty
          ? 'Tidak ditemukan. Silakan isi manual di bawah.'
          : 'Ditemukan ${results.length} hasil. Ketuk salah satu untuk mengisi form.';
    });
  }

  void _applyLookup(BookLookupResult result) {
    setState(() {
      _manualMode = true;
      _titleCtrl.text = result.title;
      _authorsCtrl.text = result.authors ?? '';
      _publisherCtrl.text = result.publisher ?? '';
      _isbnCtrl.text = result.isbn13 ?? result.isbn10 ?? '';
      _pagesCtrl.text = result.pageCount?.toString() ?? '';
      _priceCtrl.text = result.gramediaPrice != null
          ? result.gramediaPrice!.round().toString()
          : '';
      _coverUrlCtrl.text = result.coverUrl ?? '';
      _synopsisCtrl.text = result.synopsis ?? '';
      _category = result.category;
      _source = result.metadataSource;
    });
  }

  void _saveItem() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul buku/komik wajib diisi.')),
      );
      return;
    }

    final now = DateTime.now().toUtc();
    final isbn = _isbnCtrl.text.replaceAll(RegExp(r'[^0-9Xx]'), '');
    final pages = int.tryParse(_pagesCtrl.text.trim());
    final vol = int.tryParse(_volumeCtrl.text.trim());
    final price = double.tryParse(
      _priceCtrl.text.replaceAll(RegExp(r'[^0-9.]'), ''),
    );

    final item = ItemModel(
      id: LocalDatabase.generateId(),
      seriesId: _selectedSeriesId,
      isbn13: isbn.length == 13 ? isbn : null,
      isbn10: isbn.length == 10 ? isbn : null,
      title: title,
      authors: _authorsCtrl.text.trim().isEmpty ? null : _authorsCtrl.text.trim(),
      publisher:
          _publisherCtrl.text.trim().isEmpty ? null : _publisherCtrl.text.trim(),
      category: _category,
      volumeNumber: vol,
      pageCount: pages,
      coverUrl:
          _coverUrlCtrl.text.trim().isEmpty ? null : _coverUrlCtrl.text.trim(),
      synopsis:
          _synopsisCtrl.text.trim().isEmpty ? null : _synopsisCtrl.text.trim(),
      metadataSource: _source,
      ownershipStatus: _ownership,
      readingStatus: _reading,
      currentPage:
          _reading == ReadingStatus.completed ? (pages ?? 0) : 0,
      purchasePrice: price,
      shelfLocation:
          _shelfCtrl.text.trim().isEmpty ? null : _shelfCtrl.text.trim(),
      createdAt: now,
      updatedAt: now,
    );

    ref.read(appActionsProvider).saveItem(item);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${item.title}" disimpan ke SQLite lokal (pending sync).'),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final seriesList = ref.watch(seriesSummariesProvider).map((e) => e.series).toList();
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Buku / Komik'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/scanner'),
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: const Text('Scan ISBN'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          isDesktop ? 32 : 16,
          12,
          isDesktop ? 32 : 16,
          110,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.search_rounded, size: 18),
                        label: Text('Cari Judul / ISBN'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.edit_note_rounded, size: 18),
                        label: Text('Isi Manual'),
                      ),
                    ],
                    selected: {_manualMode},
                    onSelectionChanged: (v) =>
                        setState(() => _manualMode = v.first),
                  ),
                  const SizedBox(height: 16),

                  if (!_manualMode) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onSubmitted: (_) => _runLookup(),
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Atomic Habits atau 9786020633176',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _searching ? null : _runLookup,
                          child: _searching
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Cari'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _searchStatus ??
                          'Chain otomatis: Google Books → Open Library → AniList → Gramedia /ai/search (harga IDR).',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                    const SizedBox(height: 12),
                    for (final r in _lookupResults)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: ListTile(
                          onTap: () => _applyLookup(r),
                          leading: SizedBox(
                            width: 44,
                            height: 62,
                            child: CoverArt(
                              title: r.title,
                              coverUrl: r.coverUrl,
                              borderRadius: 6,
                              compact: true,
                            ),
                          ),
                          title: Text(
                            r.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            [
                              if (r.authors != null) r.authors!,
                              if (r.publisher != null) r.publisher!,
                              if (r.gramediaPrice != null)
                                'Gramedia ${formatRupiah(r.gramediaPrice)}',
                            ].join(' • '),
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                          trailing: Icon(Icons.chevron_right, color: p.brand),
                        ),
                      ),
                  ],

                  if (_manualMode) ...[
                    // Cover URL & anti-bloat note
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 68,
                            height: 98,
                            child: CoverArt(
                              title: _titleCtrl.text.isEmpty
                                  ? 'Sampul Baru'
                                  : _titleCtrl.text,
                              coverUrl: _coverUrlCtrl.text.trim(),
                              borderRadius: 8,
                              compact: true,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextField(
                                  controller: _coverUrlCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'URL Sampul (opsional)',
                                    hintText: 'https://cdn.gramedia.com/...',
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Anti-bloat: DB hanya menyimpan URL string (~80 byte) & cache thumbnail ~300px.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Judul *',
                        hintText: 'Contoh: Naruto Vol. 42',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _authorsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Penulis / Mangaka',
                        hintText: 'Contoh: Masashi Kishimoto',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Category chips
                    Text(
                      'Jenis Item',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cat in ItemCategory.values)
                          StatusChip(
                            label: categoryLabel(cat),
                            selected: _category == cat,
                            onTap: () => setState(() => _category = cat),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Series & Volume
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String?>(
                            value: _selectedSeriesId,
                            decoration: const InputDecoration(
                              labelText: 'Seri (opsional)',
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Tidak tergabung seri'),
                              ),
                              for (final s in seriesList)
                                DropdownMenuItem<String?>(
                                  value: s.id,
                                  child: Text(s.name),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _selectedSeriesId = v),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _volumeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Vol #',
                              hintText: '42',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _publisherCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Penerbit',
                              hintText: 'Elex Media / GPU',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _pagesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Halaman',
                              hintText: '192',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _isbnCtrl,
                            decoration: const InputDecoration(
                              labelText: 'ISBN-13 / ISBN-10 (opsional)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Harga Beli (Rp)',
                              hintText: '45000',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _shelfCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi Rak (opsional)',
                        hintText: 'Contoh: Rak Komik 2',
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Status Kepemilikan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final os in OwnershipStatus.values)
                          StatusChip(
                            label: ownershipLabel(os),
                            selected: _ownership == os,
                            onTap: () => setState(() => _ownership = os),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Text(
                      'Status Baca',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final rs in ReadingStatus.values)
                          StatusChip(
                            label: readingStatusLabel(rs),
                            selected: _reading == rs,
                            onTap: () => setState(() => _reading = rs),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _manualMode ? _saveItem : () => setState(() => _manualMode = true),
            icon: Icon(
              _manualMode ? Icons.save_rounded : Icons.edit_note_rounded,
            ),
            label: Text(
              _manualMode
                  ? 'Simpan ke Pustaka (Lokal & Sync)'
                  : 'Lanjut Isi Form Manual',
            ),
          ),
        ),
      ),
    );
  }
}

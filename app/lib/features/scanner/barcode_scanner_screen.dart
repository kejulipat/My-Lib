import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/db/local_database.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/cover_art.dart';

class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final _manualIsbnCtrl = TextEditingController();
  bool _batchMode = false;
  bool _busy = false;
  String? _lastScannedCode;
  final List<BookLookupResult> _batchQueue = [];
  BookLookupResult? _previewResult;

  bool get _supportsCamera =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void dispose() {
    _manualIsbnCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleIsbn(String rawCode) async {
    final clean = rawCode.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (clean.length < 10 || _busy) return;
    if (_batchMode && _lastScannedCode == clean) return;

    setState(() {
      _busy = true;
      _lastScannedCode = clean;
    });

    final db = ref.read(localDatabaseProvider);
    final existing = db.findItemByIsbn(clean);
    if (existing != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ISBN sudah ada di koleksi: "${existing.title}" (cek duplikat).',
          ),
        ),
      );
    }

    final hits =
        await ref.read(bookLookupServiceProvider).lookupByIsbn(clean);
    if (!mounted) return;

    setState(() {
      _busy = false;
      if (hits.isNotEmpty) {
        if (_batchMode) {
          _batchQueue.add(hits.first);
        } else {
          _previewResult = hits.first;
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ISBN $clean tidak ditemukan di API.')),
        );
      }
    });
  }

  void _savePreview(BookLookupResult result) {
    final now = DateTime.now().toUtc();
    ref.read(appActionsProvider).saveItem(
          ItemModel(
            id: LocalDatabase.generateId(),
            isbn13: result.isbn13,
            isbn10: result.isbn10,
            title: result.title,
            authors: result.authors,
            publisher: result.publisher,
            category: result.category,
            pageCount: result.pageCount,
            coverUrl: result.coverUrl,
            synopsis: result.synopsis,
            metadataSource: result.metadataSource,
            ownershipStatus: OwnershipStatus.owned,
            readingStatus: ReadingStatus.unread,
            purchasePrice: result.gramediaPrice,
            createdAt: now,
            updatedAt: now,
          ),
        );
    setState(() => _previewResult = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${result.title}" ditambahkan ke Pustaka.')),
    );
  }

  void _saveBatchAll() {
    for (final r in _batchQueue) {
      _savePreview(r);
    }
    setState(() => _batchQueue.clear());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barcode ISBN'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilterChip(
              selected: _batchMode,
              onSelected: (v) => setState(() => _batchMode = v),
              label: Text(_batchMode ? 'Batch Mode' : 'Single Scan'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _supportsCamera
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            final value = barcode.rawValue;
                            if (value != null) {
                              _handleIsbn(value);
                              break;
                            }
                          }
                        },
                      ),
                      Center(
                        child: Container(
                          width: 260,
                          height: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p.brand, width: 3),
                          ),
                        ),
                      ),
                      if (_busy)
                        Container(
                          color: Colors.black.withValues(alpha: 0.45),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    ],
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Container(
                        margin: const EdgeInsets.all(24),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.desktop_windows_rounded,
                              size: 48,
                              color: p.brand,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Mode Desktop (Input ISBN Cepat)',
                              style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pemindai kamera ML Kit aktif di Android. Di Windows Desktop, masukkan ISBN-13 / barcode scanner USB di bawah atau scan lewat HP Android (auto-sync Supabase).',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.textMuted,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _manualIsbnCtrl,
                              onSubmitted: _handleIsbn,
                              decoration: const InputDecoration(
                                labelText: 'ISBN-13 / EAN-13',
                                hintText: 'Contoh: 9786020633176',
                                prefixIcon: Icon(Icons.qr_code_rounded),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _handleIsbn(_manualIsbnCtrl.text),
                                icon: const Icon(Icons.search_rounded),
                                label: Text(
                                  _busy
                                      ? 'Mencari...'
                                      : 'Auto-Lookup ISBN + Gramedia',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),

          // Bottom Sheet Preview (Single or Batch)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.border)),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              top: false,
              child: _previewResult != null
                  ? Row(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 82,
                          child: CoverArt(
                            title: _previewResult!.title,
                            coverUrl: _previewResult!.coverUrl,
                            borderRadius: 8,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _previewResult!.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _previewResult!.authors ??
                                    _previewResult!.publisher ??
                                    'Metadata ditemukan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textMuted,
                                ),
                              ),
                              if (_previewResult!.gramediaPrice != null)
                                Text(
                                  'Gramedia: ${formatRupiah(_previewResult!.gramediaPrice)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.brand,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () => _savePreview(_previewResult!),
                          child: const Text('Simpan'),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            _batchMode
                                ? 'Antrean Batch: ${_batchQueue.length} buku siap disimpan'
                                : 'Arahkan kamera ke barcode ISBN-13 / EAN-13 atau ketik manual.',
                            style: TextStyle(fontSize: 12.5, color: p.textMuted),
                          ),
                        ),
                        if (_batchMode && _batchQueue.isNotEmpty)
                          FilledButton(
                            onPressed: _saveBatchAll,
                            child: Text('Simpan (${_batchQueue.length})'),
                          )
                        else
                          TextButton(
                            onPressed: () => context.push('/add'),
                            child: const Text('Isi Manual'),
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

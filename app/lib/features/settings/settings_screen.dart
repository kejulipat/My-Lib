import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _syncing = false;

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    final result = await ref.read(appActionsProvider).syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.hasError
              ? result.error!
              : 'Sync selesai: ${result.pushed} dikirim, ${result.pulled} diterima.',
        ),
      ),
    );
  }

  Future<void> _exportCsv() async {
    final csv = ref.read(appActionsProvider).exportCsv();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export CSV Siap'),
        content: Text(
          'Koleksi (${csv.split('\n').length - 1} baris) telah disalin ke clipboard dalam format CSV.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportJsonBackup() async {
    final jsonText = ref.read(appActionsProvider).exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Backup JSON (${(jsonText.length / 1024).toStringAsFixed(1)} KB) disalin ke clipboard.',
        ),
      ),
    );
  }

  Future<void> _importJsonBackup() async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Tempel isi backup JSON dari My-Lib di sini...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      final count = ref.read(appActionsProvider).importBackupJson(raw);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore berhasil: $count baris dipulihkan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal restore JSON: $e')),
      );
    }
  }

  Future<void> _editReadingGoal() async {
    final current = ref.read(annualReadingGoalProvider);
    final ctrl = TextEditingController(text: current.toString());
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Target Baca Tahunan'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Jumlah judul per tahun',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(int.tryParse(ctrl.text.trim())),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (value != null && value > 0) {
      ref.read(appActionsProvider).setAnnualReadingGoal(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final syncMode = ref.watch(syncModeProvider);
    final pending = ref.watch(pendingSyncCountProvider);
    final themePref = ref.watch(themePreferenceProvider);
    final groupSeries = ref.watch(groupSeriesProvider);
    final autoPromo = ref.watch(autoPromoCheckProvider);
    final priceAlert = ref.watch(priceAlertEnabledProvider);
    final cacheSizeAsync = ref.watch(cacheSizeMbProvider);
    final annualGoal = ref.watch(annualReadingGoalProvider);
    final dbPath = ref.watch(localDatabaseProvider).dbPath;
    final isDesktop = MediaQuery.sizeOf(context).width >= 840;

    final syncSection = _SettingsCard(
      title: 'Database & Sinkronisasi',
      subtitle: 'Dual DB: Local SQLite + Supabase Sync (opsional)',
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mode Local-Only (Tanpa Akun)'),
          subtitle: Text(
            syncMode == SyncMode.localOnly
                ? 'Data tersimpan lokal di perangkat (0 latensi).'
                : 'Cloud Sync Supabase aktif.',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          value: syncMode == SyncMode.localOnly,
          onChanged: (localOnly) async {
            if (localOnly) {
              ref.read(appActionsProvider).switchToLocalOnly();
            } else {
              final res = await ref.read(appActionsProvider).switchToSupabase();
              if (!mounted) return;
              if (res.hasError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(res.error!)),
                );
              }
            }
          },
        ),
        const Divider(),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$pending perubahan menunggu sync',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    AppConfig.isSupabaseConfigured
                        ? 'Supabase terkonfigurasi'
                        : 'Belum ada --dart-define SUPABASE_URL',
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _syncing ? null : _syncNow,
              icon: _syncing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded, size: 18),
              label: const Text('Sync Now'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (dbPath != null)
          Text(
            'File SQLite: $dbPath',
            style: TextStyle(fontSize: 10.5, color: p.textMuted),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push('/login'),
            icon: const Icon(Icons.account_circle_outlined, size: 18),
            label: const Text('Kelola Akun Supabase'),
          ),
        ),
      ],
    );

    final appearanceSection = _SettingsCard(
      title: 'Tampilan & Pustaka',
      subtitle: 'Shelf Dark (#0D1311) & Warm Library Light (#F6F4EF)',
      children: [
        SegmentedButton<ThemePreference>(
          segments: const [
            ButtonSegment(value: ThemePreference.dark, label: Text('Gelap')),
            ButtonSegment(value: ThemePreference.light, label: Text('Terang')),
            ButtonSegment(value: ThemePreference.system, label: Text('Sistem')),
          ],
          selected: {themePref},
          onSelectionChanged: (v) =>
              ref.read(themePreferenceProvider.notifier).setTheme(v.first),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Kelompokkan Seri di Pustaka'),
          subtitle: Text(
            'Pencarian otomatis membuka tampilan per volume.',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          value: groupSeries,
          onChanged: (v) => ref.read(groupSeriesProvider.notifier).setValue(v),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Target Baca Tahunan'),
          subtitle: Text(
            '$annualGoal judul per tahun',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: TextButton(
            onPressed: _editReadingGoal,
            child: const Text('Ubah'),
          ),
        ),
      ],
    );

    final cacheSection = _SettingsCard(
      title: 'Penyimpanan & Cache Sampul',
      subtitle: 'Anti-bloat LRU thumbnail cache (maks 100 MB)',
      children: [
        cacheSizeAsync.when(
          data: (mb) {
            final ratio = (mb / AppConfig.defaultCacheMaxMb).clamp(0.0, 1.0);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${mb.toStringAsFixed(1)} MB / ${AppConfig.defaultCacheMaxMb} MB',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await ref.read(appActionsProvider).clearCoverCache();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Cache sampul berhasil dibersihkan.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Bersihkan Cache'),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: p.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(p.brand),
                  ),
                ),
              ],
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Gagal menghitung ukuran cache.'),
        ),
      ],
    );

    final integrationSection = _SettingsCard(
      title: 'Gramedia Promo & Backup Data',
      subtitle: 'Endpoint resmi /ai/search, /ai/promos & /ai/flash-sale',
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cek Promo Gramedia Otomatis'),
          value: autoPromo,
          onChanged: (v) =>
              ref.read(autoPromoCheckProvider.notifier).setValue(v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Alert Harga di Bawah Target'),
          value: priceAlert,
          onChanged: (v) =>
              ref.read(priceAlertEnabledProvider.notifier).setValue(v),
        ),
        const Divider(),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _exportCsv,
              icon: const Icon(Icons.table_chart_outlined, size: 18),
              label: const Text('Export CSV'),
            ),
            OutlinedButton.icon(
              onPressed: _exportJsonBackup,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Backup JSON'),
            ),
            OutlinedButton.icon(
              onPressed: _importJsonBackup,
              icon: const Icon(Icons.upload_rounded, size: 18),
              label: const Text('Restore JSON'),
            ),
          ],
        ),
      ],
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
            Text(
              'Pengaturan',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        syncSection,
                        const SizedBox(height: 16),
                        cacheSection,
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      children: [
                        appearanceSection,
                        const SizedBox(height: 16),
                        integrationSection,
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              syncSection,
              const SizedBox(height: 14),
              appearanceSection,
              const SizedBox(height: 14),
              cacheSection,
              const SizedBox(height: 14),
              integrationSection,
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 12, color: p.textMuted)),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

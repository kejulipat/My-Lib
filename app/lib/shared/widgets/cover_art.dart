import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Deterministic cover gradients so offline / mock books look like rich,
/// cohesive Cover-First posters matching the Figma draft.
List<Color> coverGradientFor(String title) {
  final t = title.toLowerCase();
  if (t.contains('atomic')) {
    return const [Color(0xFF1F6E5C), Color(0xFF0E332B)];
  }
  if (t.contains('naruto')) {
    return const [Color(0xFFD9642B), Color(0xFF6B2810)];
  }
  if (t.contains('one piece')) {
    return const [Color(0xFF1D4E89), Color(0xFF0E2542)];
  }
  if (t.contains('bumi') || t.contains('bulan') || t.contains('matahari')) {
    return const [Color(0xFF3E4C9A), Color(0xFF1A224B)];
  }
  if (t.contains('jujutsu')) {
    return const [Color(0xFF4A2545), Color(0xFF1B1022)];
  }
  if (t.contains('solo')) {
    return const [Color(0xFF23395B), Color(0xFF0F1826)];
  }
  if (t.contains('doraemon')) {
    return const [Color(0xFF2185B8), Color(0xFF0E4566)];
  }
  if (t.contains('laut')) {
    return const [Color(0xFF165B6B), Color(0xFF0A2A34)];
  }
  if (t.contains('filosofi')) {
    return const [Color(0xFF8A5A2B), Color(0xFF3C2512)];
  }
  if (t.contains('sapiens')) {
    return const [Color(0xFF7B3F2E), Color(0xFF341812)];
  }

  const swatches = [
    [Color(0xFF2A6F60), Color(0xFF13332C)],
    [Color(0xFF8F4934), Color(0xFF422017)],
    [Color(0xFF325478), Color(0xFF18283A)],
    [Color(0xFF5D4674), Color(0xFF281D33)],
    [Color(0xFF7C6233), Color(0xFF372B15)],
  ];
  final idx = title.codeUnits.fold<int>(0, (a, b) => a + b) % swatches.length;
  return swatches[idx];
}

/// Cover artwork widget with anti-bloat LRU network caching and graceful
/// typographic poster fallback when offline or coverUrl is empty.
class CoverArt extends ConsumerWidget {
  const CoverArt({
    super.key,
    required this.title,
    this.subtitle,
    this.coverUrl,
    this.borderRadius = 10,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final String? coverUrl;
  final double borderRadius;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gradient = coverGradientFor(title);
    final cacheManager = ref.watch(coverCacheManagerProvider).instance;

    Widget fallback() {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
        padding: EdgeInsets.all(compact ? 8 : 12),
        child: Stack(
          children: [
            Positioned(
              right: -12,
              bottom: -14,
              child: Icon(
                Icons.menu_book_rounded,
                size: compact ? 46 : 64,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 18,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: compact ? 3 : 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.coverTitle(
                        fontSize: compact ? 11 : 13.5,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 9 : 10,
                          color: Colors.white.withValues(alpha: 0.78),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (coverUrl == null || coverUrl!.trim().isEmpty) {
      return fallback();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: coverUrl!,
        cacheManager: cacheManager,
        fit: BoxFit.cover,
        memCacheWidth: 360,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      ),
    );
  }
}

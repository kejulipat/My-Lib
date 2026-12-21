import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'cover_art.dart';

/// Cover-First poster card with:
/// - optional stacked card illusion for grouped series (`isStacked: true`)
/// - top-right corner badge (e.g., `14 blg`, `8/15`, `55%`, `100%`, `TBR`)
/// - bottom reading/ownership progress bar overlay
class CoverPosterCard extends StatelessWidget {
  const CoverPosterCard({
    super.key,
    required this.title,
    this.subtitle,
    this.coverUrl,
    this.badgeText,
    this.badgeColor,
    this.progress,
    this.secondaryProgress,
    this.isStacked = false,
    this.onTap,
    this.width,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final String? coverUrl;
  final String? badgeText;
  final Color? badgeColor;
  final double? progress;
  final double? secondaryProgress;
  final bool isStacked;
  final VoidCallback? onTap;
  final double? width;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final card = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 0.68,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (isStacked) ...[
                  Positioned(
                    top: -4,
                    right: -4,
                    left: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.surfaceAlt.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -2,
                    right: -2,
                    left: 4,
                    bottom: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border),
                      ),
                    ),
                  ),
                ],
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: p.shadow,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverArt(
                          title: title,
                          subtitle: subtitle,
                          coverUrl: coverUrl,
                          borderRadius: 10,
                          compact: compact,
                        ),
                        if (badgeText != null && badgeText!.isNotEmpty)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (badgeColor ?? p.brand)
                                    .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badgeText!,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        if (progress != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(10),
                              ),
                              child: Container(
                                height: 5,
                                color: Colors.black.withValues(alpha: 0.45),
                                child: Stack(
                                  children: [
                                    if (secondaryProgress != null)
                                      FractionallySizedBox(
                                        widthFactor:
                                            secondaryProgress!.clamp(0.0, 1.0),
                                        child: Container(
                                          color: p.brand.withValues(alpha: 0.45),
                                        ),
                                      ),
                                    FractionallySizedBox(
                                      widthFactor: progress!.clamp(0.0, 1.0),
                                      child: Container(color: p.brand),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10 : 11,
                color: p.textMuted,
              ),
            ),
        ],
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: card);
    }
    return card;
  }
}

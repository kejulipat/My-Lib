import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/theme/app_theme.dart';

final _idrFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

String formatRupiah(num? amount) {
  if (amount == null) return '-';
  return _idrFormat.format(amount);
}

String formatCompactRupiah(num amount) {
  if (amount >= 1000000) {
    return 'Rp ${(amount / 1000000).toStringAsFixed(1)} jt';
  }
  if (amount >= 1000) {
    return 'Rp ${(amount / 1000).round()} rb';
  }
  return formatRupiah(amount);
}

String categoryLabel(ItemCategory category) {
  switch (category) {
    case ItemCategory.book:
      return 'Buku';
    case ItemCategory.comic:
      return 'Komik';
    case ItemCategory.manga:
      return 'Manga';
    case ItemCategory.lightNovel:
      return 'Light Novel';
    case ItemCategory.magazine:
      return 'Majalah';
    case ItemCategory.other:
      return 'Lainnya';
  }
}

String ownershipLabel(OwnershipStatus status) {
  switch (status) {
    case OwnershipStatus.owned:
      return 'Dimiliki';
    case OwnershipStatus.wishlist:
      return 'Wishlist';
    case OwnershipStatus.borrowed:
      return 'Dipinjam';
    case OwnershipStatus.lent:
      return 'Dipinjamkan';
    case OwnershipStatus.sold:
      return 'Dijual';
  }
}

String readingStatusLabel(ReadingStatus status) {
  switch (status) {
    case ReadingStatus.unread:
      return 'Belum Dibaca';
    case ReadingStatus.reading:
      return 'Sedang Dibaca';
    case ReadingStatus.completed:
      return 'Selesai';
    case ReadingStatus.onHold:
      return 'Ditunda';
    case ReadingStatus.dropped:
      return 'Drop';
  }
}

String storeLabel(StoreName store) {
  switch (store) {
    case StoreName.gramedia:
      return 'Gramedia';
    case StoreName.tokopedia:
      return 'Tokopedia';
    case StoreName.shopee:
      return 'Shopee';
    case StoreName.periplus:
      return 'Periplus';
    case StoreName.other:
      return 'Toko Lain';
  }
}

class StatPillCard extends StatelessWidget {
  const StatPillCard({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.accent,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tint = accent ?? p.brand;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: tint),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              style: TextStyle(fontSize: 11, color: tint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final active = color ?? p.brand;
    return Material(
      color: selected ? active.withValues(alpha: 0.18) : p.surfaceAlt,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? active : p.border,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? active : p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.percent});

  final double percent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: p.discount,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '-${percent.round()}%',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

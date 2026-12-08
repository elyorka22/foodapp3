import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsFor(status);
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: colors.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              AppStrings.orderStatusLabel(status),
              style: AppTypography.bodySmall.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _BadgeColors _colorsFor(String status) {
    switch (status) {
      case 'PENDING':
        return const _BadgeColors(AppColors.primary, AppColors.onPrimary, AppColors.onPrimary);
      case 'ACCEPTED':
        return const _BadgeColors(AppColors.saffronTint, AppColors.saffronInk, AppColors.saffron);
      case 'PREPARING':
        return const _BadgeColors(AppColors.saffron, AppColors.ink, AppColors.ink);
      case 'COURIER_ASSIGNED':
      case 'ARRIVED_AT_RESTAURANT':
        return const _BadgeColors(AppColors.tealTint, AppColors.tealInk, AppColors.teal);
      case 'PICKED_UP':
      case 'DELIVERING':
        return const _BadgeColors(AppColors.teal, AppColors.onPrimary, AppColors.onPrimary);
      case 'DELIVERED':
        return const _BadgeColors(AppColors.greenTint, AppColors.greenInk, AppColors.green);
      case 'CANCELLED':
        return const _BadgeColors(AppColors.mutedTint, AppColors.muted, AppColors.muted);
      default:
        return const _BadgeColors(AppColors.surface2, AppColors.ink2, AppColors.ink3);
    }
  }
}

class _BadgeColors {
  const _BadgeColors(this.background, this.foreground, this.dot);
  final Color background;
  final Color foreground;
  final Color dot;
}

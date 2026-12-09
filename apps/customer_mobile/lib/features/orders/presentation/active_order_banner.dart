import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/orders/order_status_steps.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../providers/active_order_provider.dart';
import '../providers/order_tracking_provider.dart';

/// Full order summary shown on the cart page.
class ActiveOrderDetails extends ConsumerWidget {
  const ActiveOrderDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeOrderProvider);
    final token = active?.token;
    if (token == null || token.isEmpty) {
      return const SizedBox.shrink();
    }

    final track = ref.watch(orderTrackingProvider(token));
    final order = track.valueOrNull?.order;
    if (order == null || OrderStatusSteps.isTerminal(order.status)) {
      return const SizedBox.shrink();
    }

    final statusLabel =
        OrderStatusSteps.statusHint(order.status) ?? order.status;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('${AppRoutes.orderTrack}/$token'),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.orderTracking,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(statusLabel, style: AppTypography.subtitle),
                if (order.orderNumber.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${AppStrings.orderNumber}: ${order.orderNumber}',
                    style: AppTypography.bodySmall,
                  ),
                ],
                if (order.restaurantName != null &&
                    order.restaurantName!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    order.restaurantName!,
                    style: AppTypography.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (order.items.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final item in order.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '× ${item.quantity}',
                            style: AppTypography.bodySmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 6),
                Text(
                  formatSum(order.total),
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

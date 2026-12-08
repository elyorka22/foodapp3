import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../models/order_model.dart';
import 'food_app_button.dart';
import 'status_badge.dart';

class OpenOrderInProgressCard extends StatelessWidget {
  const OpenOrderInProgressCard({
    super.key,
    required this.order,
    required this.onTap,
    this.restaurantName,
    this.useRestaurantAccent = true,
    this.onReady,
  });

  final StaffOrderModel order;
  final VoidCallback onTap;
  final String? restaurantName;
  final bool useRestaurantAccent;
  final VoidCallback? onReady;

  @override
  Widget build(BuildContext context) {
    final called = order.courierRequestedAt != null;
    final ownerCard = useRestaurantAccent;
    final preview = order.items.isEmpty
        ? (restaurantName ?? order.restaurantName ?? '')
        : order.items.take(2).map((line) => '${line.quantity} × ${line.name}').join(', ');

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        ownerCard ? '№${order.orderNumber}' : '#${order.orderNumber}',
                        maxLines: 1,
                        style: AppTypography.title,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(formatSum(order.itemsTotal), style: AppTypography.title),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(preview, style: AppTypography.body),
              ],
              if (called) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.tealTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(AppStrings.courierRequested, style: AppTypography.subtitle.copyWith(color: AppColors.tealInk)),
                ),
              ] else if (onReady != null) ...[
                const SizedBox(height: 12),
                FoodAppButton(
                  label: AppStrings.requestCourier,
                  variant: FoodAppButtonVariant.secondary,
                  onPressed: onReady,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

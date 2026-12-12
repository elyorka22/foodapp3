import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../../core/utils/phone_dial.dart';
import '../models/order_model.dart';
import 'food_app_button.dart';
import 'status_badge.dart';

class NewOrderIncomingCard extends StatelessWidget {
  const NewOrderIncomingCard({
    super.key,
    required this.order,
    required this.onAccept,
    this.onReject,
    this.onDetails,
    this.restaurantName,
    this.isLoading = false,
    this.useRestaurantAccent = true,
  });

  final StaffOrderModel order;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onDetails;
  final String? restaurantName;
  final bool isLoading;
  final bool useRestaurantAccent;

  @override
  Widget build(BuildContext context) {
    final lines = order.items;
    final extra = lines.length > 4 ? lines.length - 4 : 0;
    final ago = _agoText(order.createdAt);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onDetails,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: AppColors.primary, width: 2),
            boxShadow: AppColors.cardShadow,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 6,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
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
                                '№${order.orderNumber}',
                                maxLines: 1,
                                style: AppTypography.title,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const StatusBadge(status: 'PENDING'),
                        ],
                      ),
                      if (ago != null)
                        Text(ago, style: AppTypography.caption),
                      if ((restaurantName ?? order.restaurantName) != null &&
                          !useRestaurantAccent) ...[
                        const SizedBox(height: 4),
                        Text(
                          restaurantName ?? order.restaurantName!,
                          style: AppTypography.bodySmall,
                        ),
                      ],
                      if (order.customerPhone != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(order.customerPhone!, style: AppTypography.body),
                            ),
                            IconButton(
                              onPressed: () => launchPhoneCall(order.customerPhone!),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.surface2,
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(Icons.phone_outlined, color: AppColors.ink),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(formatSum(order.itemsTotal), style: AppTypography.title),
                      const SizedBox(height: 8),
                      for (final line in lines.take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${line.quantity} × ${line.name}',
                            style: AppTypography.body,
                          ),
                        ),
                      if (extra > 0)
                        Text('+$extra ta yana', style: AppTypography.bodySmall),
                      if (order.customerComment != null &&
                          order.customerComment!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(AppStrings.orderComment, style: AppTypography.caption),
                        const SizedBox(height: 2),
                        Text(order.customerComment!, style: AppTypography.body),
                      ],
                      const SizedBox(height: 12),
                      FoodAppButton(
                        label: AppStrings.acceptOrder,
                        isLoading: isLoading,
                        onPressed: onAccept,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String? _agoText(DateTime? createdAt) {
    if (createdAt == null) return null;
    final mins = DateTime.now().difference(createdAt).inMinutes;
    if (mins < 1) return 'hozir';
    if (mins < 60) return '$mins daqiqa oldin';
    final hrs = mins ~/ 60;
    return '$hrs soat oldin';
  }
}

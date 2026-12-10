import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/orders/order_status_steps.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../../../shared/models/order_track_model.dart';
import '../providers/active_order_provider.dart';
import '../providers/order_tracking_provider.dart';
import 'order_status_window.dart';

/// Order status card. The cart also lists the dishes under the bar.
class ActiveOrderDetails extends ConsumerWidget {
  const ActiveOrderDetails({super.key, this.showItems = true});

  final bool showItems;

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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OrderStatusWindow(
        orderNumber: order.orderNumber,
        status: order.status,
        estimatedMinutes: order.estimatedMinutes,
        onTap: () => context.push('${AppRoutes.orderTrack}/$token'),
        footer: showItems ? _OrderLines(order: order) : null,
      ),
    );
  }
}

class _OrderLines extends StatelessWidget {
  const _OrderLines({required this.order});

  final OrderTrackModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (order.restaurantName != null && order.restaurantName!.isNotEmpty)
          Text(
            order.restaurantName!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall,
          ),
        if (order.items.isNotEmpty) ...[
          const SizedBox(height: 8),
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
        const SizedBox(height: 4),
        Text(
          formatSum(order.total),
          style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../../../core/utils/order_error.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../shared/models/order_track_model.dart';
import '../../../shared/widgets/food_app_button.dart' show FoodAppButton;
import '../../../shared/widgets/food_app_card.dart';
import '../providers/active_order_provider.dart';
import '../providers/order_tracking_provider.dart';
import 'order_status_window.dart';

class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.trackingToken});

  final String trackingToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(orderTrackingProvider(trackingToken));

    ref.listen(orderTrackingProvider(trackingToken), (previous, next) {
      next.when(
        data: (snapshot) {
          final order = snapshot.order;
          ref.read(activeOrderProvider.notifier).setActive(
                trackingToken,
                orderNumber: order.orderNumber,
              );
          ref.read(activeOrderProvider.notifier).syncFromOrderStatus(order.status);
        },
        error: (error, _) {
          if (isOrderMissingError(error)) {
            ref.read(activeOrderProvider.notifier).clearActive();
          }
        },
        loading: () {},
      );
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(AppStrings.orderTracking, style: AppTypography.title),
      ),
      body: track.when(
        data: (snapshot) => _TrackingBody(
          order: snapshot.order,
          isStale: snapshot.isStale,
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$e', textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.lg),
                FoodAppButton(
                  label: AppStrings.retry,
                  onPressed: () => ref.invalidate(orderTrackingProvider(trackingToken)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackingColors {
  static const line = Color(0xFFE7E0D6);
}

class _TrackingBody extends StatelessWidget {
  const _TrackingBody({
    required this.order,
    this.isStale = false,
  });

  final OrderTrackModel order;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: scrollSafePadding(
        context,
        base: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      ),
      children: [
        if (isStale)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(AppStrings.orderTrackingStale, style: AppTypography.bodySmall),
          ),
        OrderStatusWindow(
          orderNumber: order.orderNumber,
          status: order.status,
          estimatedMinutes: order.estimatedMinutes,
        ),
        const SizedBox(height: 12),
        _PlaceCard(order: order),
        const SizedBox(height: 12),
        _MoneyCard(order: order),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () => context.go('/restaurants'),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: _TrackingColors.line),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Text(
            '‹  ${AppStrings.backToRestaurants}',
            style: AppTypography.subtitle,
          ),
        ),
      ],
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.order});

  final OrderTrackModel order;

  @override
  Widget build(BuildContext context) {
    return FoodAppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (order.restaurantName != null)
            Text(order.restaurantName!, style: AppTypography.subtitle),
          const SizedBox(height: 4),
          Text(
            '${AppStrings.orderNumber} · ${order.orderNumber}',
            style: AppTypography.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.order});

  final OrderTrackModel order;

  @override
  Widget build(BuildContext context) {
    return FoodAppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        children: [
          if (order.deliveryFee != null)
            _MoneyRow(
              label: AppStrings.trackingDelivery,
              value: formatSum(order.deliveryFee),
            ),
          if (order.distanceKm != null) ...[
            const SizedBox(height: 10),
            _MoneyRow(
              label: AppStrings.trackingDistance,
              value: _km(order.distanceKm!),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: _TrackingColors.line),
          ),
          _MoneyRow(
            label: AppStrings.total,
            value: formatSum(order.total),
            strong: true,
          ),
        ],
      ),
    );
  }

  static String _km(num km) {
    final text = km == km.roundToDouble()
        ? km.round().toString()
        : km.toStringAsFixed(1).replaceAll('.', ',');
    return '$text km';
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? AppTypography.title
        : AppTypography.body.copyWith(color: AppColors.textSecondary);
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: strong ? AppTypography.title : AppTypography.subtitle),
      ],
    );
  }
}

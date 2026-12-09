import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/orders/order_status_steps.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format_sum.dart';
import '../../../core/utils/order_error.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../shared/models/order_track_model.dart';
import '../../../shared/widgets/food_app_button.dart' show FoodAppButton;
import '../../../shared/widgets/food_app_card.dart';
import '../../checkout/data/orders_repository.dart';
import '../providers/active_order_provider.dart';
import 'active_order_banner.dart';
import '../providers/order_tracking_provider.dart';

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
          trackingToken: trackingToken,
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
  static const teal = Color(0xFF1F6B73);
  static const line = Color(0xFFE7E0D6);
  static const muted = Color(0xFF8C8378);
}

class _TrackingBody extends StatelessWidget {
  const _TrackingBody({
    required this.order,
    required this.trackingToken,
    this.isStale = false,
  });

  final OrderTrackModel order;
  final String trackingToken;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    final progressIdx = OrderStatusSteps.activeIndex(order.status);
    final isCancelled = order.status == 'CANCELLED';
    final headline = OrderStatusSteps.headline(order.status);

    return ListView(
      padding: scrollSafePadding(
        context,
        base: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      ),
      children: [
        const ActiveOrderBanner(),
        if (isStale)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(AppStrings.orderTrackingStale, style: AppTypography.bodySmall),
          ),
        _StatusCard(
          headline: headline,
          cancelled: isCancelled,
          progressIndex: progressIdx,
          showLive: !OrderStatusSteps.isTerminal(order.status),
        ),
        const SizedBox(height: 12),
        _PlaceCard(order: order),
        const SizedBox(height: 12),
        _MoneyCard(order: order),
        if (order.status == 'DELIVERED') ...[
          const SizedBox(height: 12),
          _ReviewBox(trackingToken: trackingToken),
        ],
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.headline,
    required this.cancelled,
    required this.progressIndex,
    required this.showLive,
  });

  final String headline;
  final bool cancelled;
  final int progressIndex;
  final bool showLive;

  @override
  Widget build(BuildContext context) {
    return FoodAppCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showLive)
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: _TrackingColors.teal,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppStrings.liveUpdatesHint,
                  style: AppTypography.bodySmall.copyWith(color: _TrackingColors.teal),
                ),
              ],
            ),
          if (showLive) const SizedBox(height: 10),
          Text(
            cancelled ? AppStrings.orderCancelled : headline,
            style: AppTypography.display.copyWith(
              fontSize: 28,
              color: cancelled ? AppColors.danger : _TrackingColors.teal,
            ),
          ),
          if (!cancelled) ...[
            const SizedBox(height: 18),
            _SimpleProgressBar(progressIndex: progressIndex),
          ],
        ],
      ),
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

class _SimpleProgressBar extends StatelessWidget {
  const _SimpleProgressBar({required this.progressIndex});

  final int progressIndex;

  @override
  Widget build(BuildContext context) {
    final steps = OrderStatusSteps.steps;

    return LayoutBuilder(
      builder: (context, constraints) {
        final segment = constraints.maxWidth / steps.length;
        return Column(
          children: [
            SizedBox(
              height: 22,
              child: Stack(
                children: [
                  Positioned(
                    left: segment / 2,
                    right: segment / 2,
                    top: 9,
                    child: Row(
                      children: [
                        for (var i = 0; i < steps.length - 1; i++)
                          Expanded(child: _ConnectorLine(filled: progressIndex > i)),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Expanded(
                          child: Center(
                            child: _StageDot(
                              state: i < progressIndex
                                  ? _StageState.done
                                  : i == progressIndex
                                      ? _StageState.active
                                      : _StageState.pending,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final step in steps)
                  Expanded(
                    child: Text(
                      step.label,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(color: _TrackingColors.muted),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

enum _StageState { done, active, pending }

class _StageDot extends StatelessWidget {
  const _StageDot({required this.state});

  final _StageState state;

  @override
  Widget build(BuildContext context) {
    if (state == _StageState.done) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: _TrackingColors.teal,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 14),
      );
    }

    if (state == _StageState.active) {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: _TrackingColors.teal.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              color: _TrackingColors.teal,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD9D1C6), width: 2),
      ),
    );
  }
}

class _ReviewBox extends ConsumerStatefulWidget {
  const _ReviewBox({required this.trackingToken});

  final String trackingToken;

  @override
  ConsumerState<_ReviewBox> createState() => _ReviewBoxState();
}

class _ReviewBoxState extends ConsumerState<_ReviewBox> {
  int _rating = 5;
  final _comment = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return Text(AppStrings.reviewSent, style: AppTypography.subtitle);
    }
    return FoodAppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.leaveReview, style: AppTypography.subtitle),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: () => setState(() => _rating = star),
                  icon: Icon(
                    star <= _rating ? Icons.star : Icons.star_border,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _comment,
            decoration: const InputDecoration(labelText: AppStrings.reviewComment),
          ),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(
            label: AppStrings.leaveReview,
            onPressed: () async {
              try {
                await ref.read(ordersRepositoryProvider).submitReview(
                      trackingToken: widget.trackingToken,
                      rating: _rating,
                      comment: _comment.text.trim(),
                    );
                if (mounted) setState(() => _sent = true);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ConnectorLine extends StatelessWidget {
  const _ConnectorLine({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      decoration: BoxDecoration(
        color: filled ? _TrackingColors.teal : const Color(0xFFE4DDD4),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

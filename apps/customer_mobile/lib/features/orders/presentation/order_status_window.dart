import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/orders/order_status_steps.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// White order card: number, status, minutes, and a 4-part orange bar.
class OrderStatusWindow extends StatelessWidget {
  const OrderStatusWindow({
    super.key,
    required this.orderNumber,
    required this.status,
    this.estimatedMinutes,
    this.onTap,
    this.footer,
  });

  final String orderNumber;
  final String status;
  final int? estimatedMinutes;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final cancelled = status == 'CANCELLED';
    final headline = cancelled
        ? AppStrings.orderCancelled
        : OrderStatusSteps.headline(status);
    final minutes = estimatedMinutes;
    final showMinutes = !cancelled && minutes != null && minutes > 0;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x140F172A),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (orderNumber.isNotEmpty)
                Text(
                  AppStrings.orderNumberMark(orderNumber),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      headline,
                      style: AppTypography.title.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: cancelled ? AppColors.danger : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (showMinutes) ...[
                    const SizedBox(width: 12),
                    Text(
                      AppStrings.minutesShort(minutes),
                      style: AppTypography.title.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
              if (!cancelled) ...[
                const SizedBox(height: 14),
                _SegmentBar(fill: OrderStatusSteps.progressFill(status)),
              ],
              if (footer != null) ...[
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _Segment(amount: (fill - i).clamp(0, 1))),
        ],
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 6,
        child: Stack(
          children: [
            const ColoredBox(
              color: Color(0xFFE4E4E7),
              child: SizedBox.expand(),
            ),
            FractionallySizedBox(
              widthFactor: amount,
              alignment: Alignment.centerLeft,
              child: const ColoredBox(color: Color(0xFFFF6A00)),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/new_order_incoming_card.dart';
import '../../../shared/widgets/open_order_in_progress_card.dart';
import '../../orders/data/orders_repository.dart';
import '../../orders/providers/orders_provider.dart';
import '../data/restaurant_repository.dart';

class RestaurantOrdersScreen extends ConsumerStatefulWidget {
  const RestaurantOrdersScreen({super.key});

  @override
  ConsumerState<RestaurantOrdersScreen> createState() =>
      _RestaurantOrdersScreenState();
}

class _RestaurantOrdersScreenState
    extends ConsumerState<RestaurantOrdersScreen> {
  String? _actingOrderId;

  @override
  Widget build(BuildContext context) {
    final restaurant = ref.watch(_restaurantProvider);
    final orders = ref.watch(openOrdersPollingProvider);
    final name = restaurant.valueOrNull?.name ?? AppStrings.restaurantPanel;

    return Scaffold(
      backgroundColor: AppColors.backgroundRestaurant,
      body: RefreshIndicator(
        color: AppColors.restaurant,
        onRefresh: () async {
          ref.invalidate(restaurantAllOrdersPollingProvider);
          ref.invalidate(_restaurantProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: scrollSafePadding(
            context,
            base: const EdgeInsets.fromLTRB(20, 20, 20, AppSpacing.xxl),
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name, style: AppTypography.screen),
                ),
                TextButton.icon(
                  onPressed: () => context.push(AppRoutes.restaurantHistory),
                  icon: const Icon(Icons.schedule, color: AppColors.primary),
                  label: Text(
                    AppStrings.orderHistory,
                    style: AppTypography.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            orders.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  ApiException.formatError(e),
                  textAlign: TextAlign.center,
                ),
              ),
              data: (list) {
                final neu = list.where((o) => o.isPending).toList();
                final cooking = list
                    .where(
                      (o) =>
                          !o.isPending &&
                          o.courierRequestedAt == null &&
                          (o.status == 'ACCEPTED' || o.status == 'PREPARING'),
                    )
                    .toList();
                final ready = list
                    .where((o) => o.courierRequestedAt != null)
                    .toList();

                if (neu.isEmpty && cooking.isEmpty && ready.isEmpty) {
                  return const EmptyState(
                    icon: Icons.soup_kitchen_outlined,
                    title: AppStrings.noNewOrders,
                    subtitle: 'Yangi buyurtmalar shu yerda o‘zlari paydo bo‘ladi',
                  );
                }

                Widget card(StaffOrderModel order) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: order.isPending
                        ? NewOrderIncomingCard(
                            order: order,
                            isLoading: _actingOrderId == order.id,
                            onAccept: () => _acceptAndOpen(order.id),
                            onDetails: () => context.push(
                              AppRoutes.restaurantOrderDetail(order.id),
                            ),
                          )
                        : OpenOrderInProgressCard(
                            order: order,
                            onTap: () => context.push(
                              AppRoutes.restaurantOrderDetail(order.id),
                            ),
                            onReady: order.courierRequestedAt == null &&
                                    (order.status == 'PREPARING' || order.status == 'ACCEPTED')
                                ? () => _markReady(order)
                                : null,
                          ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${neu.length} yangi · ${cooking.length} tayyorlanmoqda',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    ...neu.map(card),
                    ...cooking.map(card),
                    ...ready.map(card),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptAndOpen(String orderId) async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.prepTimeTitle, style: AppTypography.title),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.2,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final choice in const [
                    (minutes: 7, label: '7'),
                    (minutes: 15, label: '15'),
                    (minutes: 25, label: '25'),
                    (minutes: 30, label: '30+'),
                  ])
                    Material(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.pop(sheetContext, choice.minutes),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(choice.label, style: AppTypography.screen),
                            Text('daqiqa', style: AppTypography.caption),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: Text(AppStrings.cancel, style: AppTypography.subtitle.copyWith(color: AppColors.primary)),
              ),
            ],
          ),
        ),
      ),
    );
    if (minutes == null || !mounted) return;
    setState(() => _actingOrderId = orderId);
    try {
      final repo = ref.read(ordersRepositoryProvider);
      await repo.updateStatus(orderId, 'ACCEPTED', estimatedMinutes: minutes);
      await repo.updateStatus(orderId, 'PREPARING');
      ref.invalidate(restaurantAllOrdersPollingProvider);
      if (mounted) {
        context.push(AppRoutes.restaurantOrderDetail(orderId));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.formatError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _actingOrderId = null);
    }
  }

  Future<void> _markReady(StaffOrderModel order) async {
    try {
      await ref.read(ordersRepositoryProvider).requestCourier(order.id);
      ref.invalidate(restaurantAllOrdersPollingProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.formatError(e))),
        );
      }
    }
  }
}

final _restaurantProvider = FutureProvider.autoDispose((ref) async {
  return ref.watch(restaurantRepositoryProvider).fetchMyRestaurant();
});

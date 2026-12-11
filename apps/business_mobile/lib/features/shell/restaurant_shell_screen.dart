import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format_sum.dart';
import '../orders/providers/orders_provider.dart';

class RestaurantShellScreen extends ConsumerWidget {
  const RestaurantShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = navigationShell.currentIndex;
    final pending = ref.watch(openOrdersPollingProvider).valueOrNull
            ?.where((order) => order.isPending)
            .toList() ??
        const [];
    final newest = pending.isEmpty ? null : pending.first;

    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (index != 0 && newest != null)
              Material(
                color: AppColors.bg,
                child: InkWell(
                  onTap: () => navigationShell.goBranch(0),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Yangi buyurtma №${newest.orderNumber} · ${formatSum(newest.itemsTotal)}',
                              style: AppTypography.subtitle.copyWith(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(child: navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: Material(
        color: AppColors.surface,
        elevation: 0,
        shadowColor: AppColors.shadow,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.line)),
            boxShadow: AppColors.sheetShadow,
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SizedBox(
              height: 76,
              child: Row(
                children: [
                  _NavItem(
                    label: AppStrings.orders,
                    icon: Icons.receipt_long_outlined,
                    selectedIcon: Icons.receipt_long,
                    selected: index == 0,
                    count: pending.length,
                    onTap: () => navigationShell.goBranch(0),
                  ),
                  _NavItem(
                    label: AppStrings.menu,
                    icon: Icons.restaurant_menu_outlined,
                    selectedIcon: Icons.restaurant_menu,
                    selected: index == 1,
                    onTap: () => navigationShell.goBranch(1),
                  ),
                  _NavItem(
                    label: AppStrings.statistics,
                    icon: Icons.bar_chart_outlined,
                    selectedIcon: Icons.bar_chart,
                    selected: index == 2,
                    onTap: () => navigationShell.goBranch(2),
                  ),
                  _NavItem(
                    label: AppStrings.profile,
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    selected: index == 3,
                    onTap: () => navigationShell.goBranch(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.ink3;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 64,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primaryTint : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(selected ? selectedIcon : icon, size: 26, color: color),
                ),
                if (count > 0)
                  Positioned(
                    right: 2,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$count',
                        style: AppTypography.caption.copyWith(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: selected ? AppColors.primary : AppColors.ink3,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

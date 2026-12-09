import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class ManagerShellScreen extends StatelessWidget {
  const ManagerShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _PlatformBadge(),
            Expanded(child: navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
          boxShadow: AppColors.sheetShadow,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 76,
            child: Row(
              children: [
                _Item(AppStrings.orders, Icons.receipt_long_outlined, Icons.receipt_long, index == 0, () => navigationShell.goBranch(0)),
                _Item(AppStrings.restaurants, Icons.storefront_outlined, Icons.storefront, index == 1, () => navigationShell.goBranch(1)),
                _Item(AppStrings.stores, Icons.shopping_bag_outlined, Icons.shopping_bag, index == 2, () => navigationShell.goBranch(2)),
                _Item(AppStrings.couriers, Icons.delivery_dining_outlined, Icons.delivery_dining, index == 3, () => navigationShell.goBranch(3)),
                _Item(AppStrings.helpRequests, Icons.support_agent_outlined, Icons.support_agent, index == 4, () => navigationShell.goBranch(4)),
                _Item(AppStrings.profile, Icons.person_outline, Icons.person, index == 5, () => navigationShell.goBranch(5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatformBadge extends StatelessWidget {
  const _PlatformBadge();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text('Platforma', style: AppTypography.caption.copyWith(color: Colors.white)),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.label, this.icon, this.selectedIcon, this.selected, this.onTap);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.ink : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(
                selected ? selectedIcon : icon,
                size: 24,
                color: selected ? Colors.white : AppColors.ink3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                color: selected ? AppColors.ink : AppColors.ink3,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

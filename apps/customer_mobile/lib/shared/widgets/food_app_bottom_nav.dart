import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import 'lucide_nav_icons.dart';

/// Bottom bar matching web `bottom-nav.tsx`: the open tab is black, the others are gray.
class FoodAppBottomNav extends StatelessWidget {
  const FoodAppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.cartCount = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int cartCount;

  static const _iconSize = 30.0;

  static const _labels = [
    AppStrings.navHome,
    AppStrings.navCart,
    AppStrings.navProfile,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: Color(0xFFF4F4F5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          // Compact like web: less air above icons and between icon + label.
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
          child: Row(
            children: List.generate(3, (index) {
              final active = index == currentIndex;
              return Expanded(
                child: Semantics(
                  label: _labels[index],
                  button: true,
                  selected: active,
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 36,
                          width: 36,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              _navIcon(index, active),
                              if (index == 1 && cartCount > 0)
                                Positioned(
                                  right: -4,
                                  top: -2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.brand,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    child: Text(
                                      cartCount > 99 ? '99+' : '$cartCount',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _labels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1,
                            letterSpacing: -0.2,
                            fontWeight:
                                active ? FontWeight.w600 : FontWeight.w500,
                            color: active
                                ? const Color(0xFF18181B)
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _navIcon(int index, bool active) {
    final color = active ? const Color(0xFF18181B) : AppColors.textMuted;
    switch (index) {
      case 0:
        return CatalogNavIcon(
          size: _iconSize,
          color: color,
        );
      case 1:
        return LucideShoppingBasketNavIcon(
          size: _iconSize,
          color: color,
        );
      default:
        return LucideUserNavIcon(
          size: _iconSize,
          color: color,
        );
    }
  }
}

/// Four rounded squares, same mark as the catalog tab in the design.
class CatalogNavIcon extends StatelessWidget {
  const CatalogNavIcon({
    super.key,
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Same 24px grid as the web icon, so it sits inside the box like the basket.
    final pad = size * 3.9 / 24;
    final inner = size - pad * 2;
    final gap = inner * 1.4 / 16.2;
    final tile = (inner - gap) / 2;
    final radius = tile * 1.85 / 7.4;

    Widget square() {
      return Container(
        width: tile,
        height: tile,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [square(), square()],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [square(), square()],
            ),
          ],
        ),
      ),
    );
  }
}

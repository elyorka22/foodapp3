import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/favorites/providers/favorites_provider.dart';
import 'circle_icon_button.dart';

/// Heart for a whole restaurant or shop, not one dish.
class PlaceFavoriteButton extends ConsumerWidget {
  const PlaceFavoriteButton({
    super.key,
    required this.businessId,
    this.onCover = false,
  });

  final String businessId;
  final bool onCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider).valueOrNull?.any(
          (item) => item.isPlace && item.businessId == businessId,
        ) ??
        false;
    final icon = saved ? Icons.favorite_rounded : Icons.favorite_border_rounded;
    final color = saved ? const Color(0xFFE11D48) : (onCover ? Colors.white : AppColors.textPrimary);

    if (onCover) {
      return Material(
        color: Colors.white.withValues(alpha: 0.22),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _toggle(context, ref),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      );
    }

    return CircleIconButton(
      icon: icon,
      iconColor: color,
      onTap: () => _toggle(context, ref),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.favoritesNeedAccount)),
      );
      context.push('/profile/login');
      return;
    }
    try {
      await ref.read(favoritesProvider.notifier).togglePlace(businessId);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.errorGeneric)),
      );
    }
  }
}

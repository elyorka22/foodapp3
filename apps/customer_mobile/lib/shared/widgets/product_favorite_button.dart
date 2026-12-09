import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/favorites/providers/favorites_provider.dart';

class ProductFavoriteButton extends ConsumerWidget {
  const ProductFavoriteButton({
    super.key,
    required this.productId,
    required this.businessId,
  });

  final String productId;
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoritesProvider).valueOrNull?.any(
          (item) => item.productId == productId,
        ) ??
        false;
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _toggle(context, ref),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 18,
            color: saved ? const Color(0xFFE11D48) : const Color(0xFF3F3F46),
          ),
        ),
      ),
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
      await ref.read(favoritesProvider.notifier).toggle(
            productId: productId,
            businessId: businessId,
          );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.errorGeneric)),
      );
    }
  }
}

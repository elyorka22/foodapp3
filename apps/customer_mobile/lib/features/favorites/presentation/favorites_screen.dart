import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format_sum.dart';
import '../../../core/utils/image_url.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/favorites_repository.dart';
import '../providers/favorites_provider.dart';
import '../../../shared/widgets/menu_product_image.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(AppStrings.favoritesTitle),
      ),
      body: favorites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(favoritesProvider),
            child: const Text(AppStrings.retry),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  AppStrings.noFavorites,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _FavoriteRow(item: items[index]);
            },
          );
        },
      ),
    );
  }
}

class _FavoriteRow extends ConsumerWidget {
  const _FavoriteRow({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageUrl = resolveImageUrl(item.imageUrl);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (item.businessSlug.isEmpty) return;
          final path = item.businessKind == 'RESTAURANT'
              ? '/restaurants/${item.businessSlug}'
              : '/stores/${item.businessSlug}';
          context.go(path);
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: imageUrl != null
                      ? MenuProductImage(imageUrl: imageUrl)
                      : const ColoredBox(
                          color: AppColors.border,
                          child: Center(child: Text('🍽')),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (!item.isPlace) ...[
                      Text(
                        item.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (item.comparePrice != null &&
                          item.comparePrice!.toDouble() > item.price.toDouble())
                        Text(
                          formatSum(item.comparePrice),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      Text(
                        formatSum(item.price),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: () async {
                  final user = ref.read(authStateProvider).valueOrNull;
                  if (user == null) return;
                  try {
                    if (item.isPlace) {
                      await ref.read(favoritesProvider.notifier).togglePlace(item.businessId);
                    } else {
                      await ref.read(favoritesProvider.notifier).toggle(
                            productId: item.productId,
                            businessId: item.businessId,
                          );
                    }
                  } catch (_) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(AppStrings.errorGeneric)),
                    );
                  }
                },
                icon: const Icon(Icons.favorite_rounded, color: Color(0xFFE11D48)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/public_settings_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/home_service_cards.dart';
import '../../../shared/models/business_model.dart';
import '../../cities/providers/city_services_provider.dart';
import '../../stores/providers/stores_provider.dart';

class HomeCategoriesScreen extends ConsumerWidget {
  const HomeCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(publicSettingsProvider);
    final typesAsync = ref.watch(businessTypesProvider);
    final overrides = settingsAsync.valueOrNull?.homeServiceCards;
    final types = [...(typesAsync.valueOrNull ?? const <BusinessTypeModel>[])]
      ..sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));
    final settingsReady = settingsAsync.hasValue || settingsAsync.hasError;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          AppStrings.storeAllCategories,
          style: AppTypography.title.copyWith(fontSize: 17),
        ),
      ),
      body: (typesAsync.isLoading && types.isEmpty) || !settingsReady
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1,
              ),
              itemCount: types.length,
              itemBuilder: (context, index) {
                final type = types[index];
                final layout = layoutForBusinessTypeSlug(
                  slug: type.slug,
                  imageUrl: type.imageUrl,
                  overrides: overrides,
                );
                final route = type.isRestaurantType
                    ? AppRoutes.allRestaurants
                    : '/stores/${type.slug}';
                return Material(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(22),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      final closed = await cityServiceIsClosed(ref, type.slug);
                      if (!context.mounted) return;
                      if (closed) {
                        showServiceClosedDialog(context, serviceName: type.name);
                        return;
                      }
                      context.push(route);
                    },
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final imageW = box.maxWidth * 0.72;
                        final imageH = box.maxHeight * 0.62;
                        return Stack(
                          children: [
                            if (layout.imageUrl.trim().isNotEmpty)
                              Positioned(
                                right: 4,
                                bottom: 4,
                                width: imageW,
                                height: imageH,
                                child: CachedNetworkImage(
                                  imageUrl: layout.imageUrl,
                                  fit: BoxFit.contain,
                                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                                ),
                              )
                            else
                              const Positioned(
                                right: 8,
                                bottom: 8,
                                child: _CategoryFallbackIcon(),
                              ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                type.name,
                                style: AppTypography.subtitle.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CategoryFallbackIcon extends StatelessWidget {
  const _CategoryFallbackIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.storefront_outlined, size: 22, color: Color(0xFF3F3F46)),
    );
  }
}

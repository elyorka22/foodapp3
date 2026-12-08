import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/public_settings_provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/home_service_cards.dart';
import '../../features/cities/providers/city_services_provider.dart';
import '../../features/stores/providers/stores_provider.dart';
import '../models/business_model.dart';


/// Home bento: tall restaurants, flowers, and the overlapping more-services card.
class HomeServiceGrid extends ConsumerWidget {
  const HomeServiceGrid({super.key});

  static const _gridHeight = 228.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overrides =
        ref.watch(publicSettingsProvider).valueOrNull?.homeServiceCards;
    final typesAsync = ref.watch(businessTypesProvider);
    final types = typesAsync.valueOrNull ?? const <BusinessTypeModel>[];

    BusinessTypeModel? restaurant;
    BusinessTypeModel? flowers;
    for (final type in types) {
      if (restaurant == null && type.isRestaurantType) restaurant = type;
      if (flowers == null && type.slug.toLowerCase() == 'flowers') {
        flowers = type;
      }
    }

    if (typesAsync.isLoading && types.isEmpty) {
      return const _GridSkeleton();
    }

    String etaFor(BusinessTypeModel? type, String fallback) {
      final text = type?.description?.trim();
      if (text != null && text.isNotEmpty) return text;
      return fallback;
    }

    final back = mergeHomeServiceCard(
      HomeServiceCardKey.moreTop,
      overrides?[HomeServiceCardKey.moreTop],
    );
    final front = mergeHomeServiceCard(
      HomeServiceCardKey.moreBottom,
      overrides?[HomeServiceCardKey.moreBottom],
    );

    return SizedBox(
      height: _gridHeight,
      child: Row(
        children: [
          Expanded(
            child: _ServiceTile(
              title: restaurant?.name.trim().isNotEmpty == true
                  ? restaurant!.name.trim()
                  : AppStrings.homeServiceRestaurants,
              eta: etaFor(restaurant, AppStrings.homeServiceRestaurantsEta),
              slug: restaurant?.slug ?? 'restaurant',
              route: AppRoutes.allRestaurants,
              iconData: Icons.restaurant_outlined,
              badge: AppStrings.homeServiceDeliveryBadge,
              tall: true,
              layout: layoutForBusinessTypeSlug(
                slug: restaurant?.slug ?? 'restaurants',
                imageUrl: restaurant?.imageUrl,
                overrides: overrides,
              ),
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: _ServiceTile(
                    title: flowers?.name.trim().isNotEmpty == true
                        ? flowers!.name.trim()
                        : AppStrings.homeServiceFlowers,
                    eta: etaFor(flowers, AppStrings.homeServiceFlowersEta),
                    slug: flowers?.slug ?? 'flowers',
                    route: '/stores/${flowers?.slug ?? 'flowers'}',
                    iconData: Icons.local_florist_outlined,
                    layout: layoutForBusinessTypeSlug(
                      slug: flowers?.slug ?? 'flowers',
                      imageUrl: flowers?.imageUrl,
                      overrides: overrides,
                    ),
                  ),
                ),
                const SizedBox(height: _gap),
                Expanded(
                  child: _MoreServicesCard(back: back, front: front),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = AppColors.background;
    final radius = BorderRadius.circular(22);
    return SizedBox(
      height: HomeServiceGrid._gridHeight,
      child: Row(
        children: [
          Expanded(child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: radius))),
          const SizedBox(width: HomeServiceGrid._gap),
          Expanded(
            child: Column(
              children: [
                Expanded(child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: radius))),
                const SizedBox(height: HomeServiceGrid._gap),
                Expanded(child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: radius))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreServicesCard extends StatelessWidget {
  const _MoreServicesCard({required this.back, required this.front});

  final HomeServiceCardLayout back;
  final HomeServiceCardLayout front;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Material(
      color: AppColors.background,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.homeCategories),
        borderRadius: radius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                _FanImage(layout: back, tileWidth: constraints.maxWidth),
                _FanImage(layout: front, tileWidth: constraints.maxWidth),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.homeMoreServices,
                        style: AppTypography.subtitle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward, size: 16),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FanImage extends StatelessWidget {
  const _FanImage({required this.layout, required this.tileWidth});

  final HomeServiceCardLayout layout;
  final double tileWidth;

  @override
  Widget build(BuildContext context) {
    final url = layout.imageUrl.trim();
    if (url.isEmpty) return const SizedBox.shrink();
    final imageW = tileWidth * layout.widthPercent / 100;
    return Positioned(
      right: layout.right,
      bottom: layout.bottom,
      child: Transform.rotate(
        angle: layout.rotateRadians,
        alignment: Alignment.center,
        child: CachedNetworkImage(
          imageUrl: url,
          width: imageW,
          fit: BoxFit.fitWidth,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          placeholder: (_, __) => SizedBox(width: imageW, height: imageW * 0.75),
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _ServiceTile extends ConsumerWidget {
  const _ServiceTile({
    required this.title,
    required this.eta,
    required this.slug,
    required this.route,
    required this.iconData,
    required this.layout,
    this.badge,
    this.tall = false,
  });

  final String title;
  final String eta;
  final String slug;
  final String route;
  final IconData iconData;
  final HomeServiceCardLayout layout;
  final String? badge;
  final bool tall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radius = BorderRadius.circular(22);

    return Material(
      color: AppColors.background,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final closed = await cityServiceIsClosed(ref, slug);
          if (!context.mounted) return;
          if (closed) {
            showServiceClosedDialog(context, serviceName: title);
            return;
          }
          context.push(route);
        },
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: radius,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tileW = constraints.maxWidth;
              final imageW = tileW * layout.widthPercent / 100;
              final hasImage = layout.imageUrl.trim().isNotEmpty;

              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  if (hasImage)
                    Positioned(
                      right: layout.right,
                      bottom: layout.bottom,
                      child: Transform.rotate(
                        angle: layout.rotateRadians,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: imageW,
                          child: CachedNetworkImage(
                            imageUrl: layout.imageUrl,
                            width: imageW,
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.center,
                            fadeInDuration: Duration.zero,
                            fadeOutDuration: Duration.zero,
                            placeholder: (_, __) => SizedBox(
                              width: imageW,
                              height: imageW * 0.85,
                            ),
                            errorWidget: (_, __, ___) => Align(
                              alignment: Alignment.bottomRight,
                              child: _FallbackIcon(iconData: iconData),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.bottomRight,
                      child: _FallbackIcon(iconData: iconData),
                    ),
                  Padding(
                    padding: EdgeInsets.all(tall ? 16 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.subtitle.copyWith(
                            fontSize: tall ? 18 : 13,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eta,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF18181B),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.pillRadius),
                            ),
                            child: Text(
                              badge!,
                              style: AppTypography.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FallbackIcon extends StatelessWidget {
  const _FallbackIcon({required this.iconData});

  final IconData iconData;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      margin: const EdgeInsets.only(right: 4, bottom: 4),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE4E4E7), Color(0xFFF4F4F5)],
        ),
      ),
      child: Icon(
        iconData,
        size: 30,
        color: AppColors.textPrimary,
      ),
    );
  }
}

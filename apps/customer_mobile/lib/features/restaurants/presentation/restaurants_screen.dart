import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/public_settings_provider.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/home_headline.dart';
import '../../../shared/widgets/home_local_shops_carousel.dart';
import '../../../shared/widgets/home_partner_carousel.dart';
import '../../../shared/widgets/home_promo_banners.dart';
import '../../../shared/widgets/home_restaurants_carousel.dart';
import '../../../shared/widgets/home_service_grid.dart';
import '../../../shared/models/business_model.dart';
import '../../cities/providers/city_services_provider.dart';
import '../../stores/providers/stores_provider.dart';
import '../providers/restaurants_provider.dart';

BusinessTypeModel? _typeBySlugs(List<BusinessTypeModel> types, List<String> slugs) {
  for (final type in types) {
    if (slugs.contains(type.slug.toLowerCase())) return type;
  }
  return null;
}

/// Home tab — same island as the web home.
class RestaurantsScreen extends ConsumerWidget {
  const RestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final types = ref.watch(businessTypesProvider).valueOrNull ?? const <BusinessTypeModel>[];
    String restaurantTitle = AppStrings.restaurants;
    String restaurantSlug = '';
    for (final type in types) {
      if (type.isRestaurantType) {
        restaurantSlug = type.slug;
        if (type.name.trim().isNotEmpty) restaurantTitle = type.name.trim();
        break;
      }
    }
    final restaurantClosed = ref.watch(cityServiceClosedProvider(restaurantSlug));
    final flowerType = _typeBySlugs(types, const ['flowers', 'flower']);
    final flowerSlug = flowerType?.slug ?? 'flowers';
    final flowerClosed = ref.watch(cityServiceClosedProvider(flowerSlug));
    final localType = _typeBySlugs(types, const ['local']);
    final localSlug = localType?.slug ?? 'local';
    final localClosed = ref.watch(cityServiceClosedProvider(localSlug));
    final banners = ref.watch(bannersProvider);
    final restaurants = ref.watch(restaurantsListProvider(null));
    final flowerStores = ref.watch(storesListProvider(StoresQuery(typeSlug: flowerSlug)));
    final localStores = ref.watch(storesListProvider(StoresQuery(typeSlug: localSlug)));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _CoveringIsland(
        onRefresh: () async {
          ref.invalidate(publicSettingsProvider);
          ref.invalidate(bannersProvider);
          ref.invalidate(restaurantsListProvider);
          ref.invalidate(storesListProvider);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HomeServiceGrid(),
            HomePromoBanners(
              banners: banners.valueOrNull ?? const [],
              isLoading: banners.isLoading,
            ),
            if (!restaurantClosed &&
                (restaurants.isLoading ||
                    (restaurants.valueOrNull?.isNotEmpty ?? false)))
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: HomeRestaurantsCarousel(
                  restaurants: restaurants.valueOrNull ?? const [],
                  isLoading: restaurants.isLoading,
                  total: restaurants.valueOrNull?.length,
                  title: restaurantTitle,
                ),
              ),
            if (!localClosed &&
                (localStores.isLoading ||
                    (localStores.valueOrNull?.isNotEmpty ?? false)))
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: HomeLocalShopsCarousel(
                  title: localType?.name.trim().isNotEmpty == true
                      ? localType!.name.trim()
                      : AppStrings.homeMoreServices,
                  seeAllRoute: '/stores/$localSlug',
                  stores: localStores.valueOrNull ?? const [],
                  isLoading: localStores.isLoading,
                ),
              ),
            if (!flowerClosed &&
                (flowerStores.isLoading ||
                    (flowerStores.valueOrNull?.isNotEmpty ?? false)))
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: HomePartnerCarousel(
                  title: flowerType?.name.trim().isNotEmpty == true
                      ? flowerType!.name.trim()
                      : AppStrings.homeServiceFlowers,
                  seeAllRoute: '/stores/$flowerSlug',
                  stores: flowerStores.valueOrNull ?? const [],
                  isLoading: flowerStores.isLoading,
                ),
              ),
            if (restaurants.hasError) ...[
              const SizedBox(height: 16),
              Text(
                ApiException.formatError(restaurants.error!),
                style: AppTypography.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// City and bell stay put. The white sheet scrolls up and covers them.
class _CoveringIsland extends StatefulWidget {
  const _CoveringIsland({
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<_CoveringIsland> createState() => _CoveringIslandState();
}

class _CoveringIslandState extends State<_CoveringIsland> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;
    // 10px top pad + 44px city row + 12px gap before the sheet.
    const headerBody = 66.0;
    final headerHeight = safeTop + headerBody;

    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: _scroll,
          builder: (context, _) {
            final offset = _scroll.hasClients ? _scroll.offset : 0.0;
            final visibleHeader =
                (headerHeight - offset).clamp(0.0, headerHeight);
            final radius = visibleHeader <= 1 ? 0.0 : 32.0;

            return Stack(
              children: [
                RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: widget.onRefresh,
                  child: ListView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: headerHeight),
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(radius),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          child: widget.child,
                        ),
                      ),
                    ],
                  ),
                ),
                if (visibleHeader > 0)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: visibleHeader,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minHeight: headerHeight,
                        maxHeight: headerHeight,
                        child: Padding(
                          padding:
                              EdgeInsets.fromLTRB(16, safeTop + 10, 16, 12),
                          child: const HomeHeadline(),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

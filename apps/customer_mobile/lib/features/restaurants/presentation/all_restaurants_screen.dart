import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/image_framing.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../features/cities/providers/city_services_provider.dart';
import '../../../shared/models/business_model.dart';
import '../../../shared/models/dish_category_model.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../stores/providers/stores_provider.dart';
import '../../../shared/widgets/home_promo_banners.dart';
import '../../../shared/widgets/menu_product_card.dart';
import '../../../shared/widgets/restaurant_list_card.dart';
import '../providers/dish_categories_provider.dart';
import '../providers/restaurants_provider.dart';

class AllRestaurantsScreen extends ConsumerStatefulWidget {
  const AllRestaurantsScreen({super.key});

  @override
  ConsumerState<AllRestaurantsScreen> createState() =>
      _AllRestaurantsScreenState();
}

class _AllRestaurantsScreenState extends ConsumerState<AllRestaurantsScreen> {
  final _searchController = TextEditingController();
  bool _searchOpen = false;
  String _search = '';
  Timer? _searchTimer;
  String? _activeCategory;

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() => _search = '');
      return;
    }
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _search = trimmed);
    });
  }

  List<RestaurantModel> _filter(List<RestaurantModel> source) {
    var list = List<RestaurantModel>.from(source);
    if (_activeCategory != null) {
      final anyHasCats = source.any((r) => (r.categories ?? []).isNotEmpty);
      if (anyHasCats) {
        list = list
            .where(
              (r) => (r.categories ?? []).any(
                (c) => c.slug == _activeCategory || c.id == _activeCategory,
              ),
            )
            .toList();
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final search = _search;
    final restaurants = ref.watch(restaurantsListProvider(null));
    final dishes = search.isEmpty ? null : ref.watch(dishSearchProvider(search));
    final banners = ref.watch(bannersProvider);
    final categories = ref.watch(dishCategoriesProvider);
    final types = ref.watch(businessTypesProvider).valueOrNull ?? const <BusinessTypeModel>[];
    String restaurantSlug = '';
    for (final type in types) {
      if (type.isRestaurantType) {
        restaurantSlug = type.slug;
        break;
      }
    }
    final serviceClosed = ref.watch(cityServiceClosedProvider(restaurantSlug));
    if (serviceClosed) return const ServiceClosedPage();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(restaurantsListProvider);
            ref.invalidate(dishSearchProvider);
            ref.invalidate(dishCategoriesProvider);
            ref.invalidate(bannersProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              if (_searchOpen)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: AppStrings.searchDishes,
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: const Color(0xFFF4F4F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: _onSearchChanged,
                    ),
                  ),
                ),
              if (search.isEmpty)
                SliverToBoxAdapter(
                  child: categories.when(
                    data: (list) => _cuisineRow(list),
                    loading: () => const SizedBox(height: 8),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ),
              if (search.isEmpty)
                SliverToBoxAdapter(
                  child: DishPicksStrip(
                    banners: banners.valueOrNull ?? const [],
                  ),
                ),
              if (dishes != null)
                dishes.when(
                  data: (list) {
                    final hits = list
                        .where((hit) => hit.restaurantSlug.isNotEmpty)
                        .toList();
                    if (hits.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Text(
                            AppStrings.searchNoResults,
                            style: AppTypography.body,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: scrollSafePadding(
                        context,
                        base: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.xl,
                        ),
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(_dishRows(hits)),
                      ),
                    );
                  },
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (e, _) => SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        ApiException.formatError(e),
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                restaurants.when(
                data: (list) {
                  final filtered = _filter(list);
                  if (filtered.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          AppStrings.restaurantsComingSoon,
                          style: AppTypography.body,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: scrollSafePadding(
                      context,
                      base: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                    ),
                    sliver: SliverList.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, i) {
                        final r = filtered[i];
                        return RestaurantListCard(
                          restaurant: r,
                          onTap: () => context.push('/restaurants/${r.slug}'),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      ApiException.formatError(e),
                      style: AppTypography.bodySmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _dishRows(List<DishSearchHit> hits) {
    final rows = <Widget>[];
    for (var i = 0; i < hits.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      final right = i + 1 < hits.length ? _dishCard(hits[i + 1]) : const SizedBox.shrink();
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _dishCard(hits[i])),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        ),
      );
    }
    return rows;
  }

  Widget _dishCard(DishSearchHit hit) {
    final slug = hit.restaurantSlug;
    void openRestaurant() => context.push('/restaurants/$slug');
    return MenuProductCard(
      product: hit.product,
      quantity: 0,
      disabled: false,
      businessId: hit.restaurantId,
      placeName: hit.restaurantName,
      showCartButton: false,
      onAdd: () {},
      onRemove: () {},
      onOpenDetails: openRestaurant,
    );
  }

  String _pageTitle() {
    final types = ref.watch(businessTypesProvider).valueOrNull ?? const <BusinessTypeModel>[];
    for (final type in types) {
      if (type.isRestaurantType && type.name.trim().isNotEmpty) {
        return type.name.trim();
      }
    }
    return AppStrings.restaurants;
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.chevron_left, size: 28),
          ),
          Expanded(
            child: Text(
              _pageTitle(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _searchOpen = !_searchOpen),
            icon: const Icon(Icons.search, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _cuisineRow(List<DishCategoryModel> categories) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final cat = categories[i];
          final active = _activeCategory == cat.slug;
          final img = cat.resolvedImageUrl;
          return GestureDetector(
            onTap: () => setState(() {
              _activeCategory = active ? null : cat.slug;
            }),
            child: SizedBox(
              width: 84,
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                      border: Border.all(
                        color: active ? AppColors.primary : Colors.transparent,
                        width: active ? 2 : 0,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: img != null
                        ? FramedCoverImage(
                            imageUrl: img,
                            imageScale: cat.imageScale,
                            imagePositionX: cat.imagePositionX,
                            imagePositionY: cat.imagePositionY,
                            error: Center(
                              child: Text(
                                cat.name.isNotEmpty ? cat.name[0] : '?',
                                style: AppTypography.subtitle,
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              cat.name.isNotEmpty ? cat.name[0] : '?',
                              style: AppTypography.subtitle,
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

}

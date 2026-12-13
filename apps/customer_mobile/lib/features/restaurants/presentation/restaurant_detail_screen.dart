import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/image_url.dart';
import '../../../shared/models/banner_model.dart';
import '../../../shared/models/dish_category_model.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../../shared/widgets/banner_slot_carousel.dart';
import '../../../shared/widgets/business_availability_badge.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/menu_product_card.dart';
import '../../../shared/widgets/place_favorite_button.dart';
import '../../../shared/widgets/product_info_sheet.dart';
import '../../../shared/widgets/product_size_sheet.dart';
import '../../../shared/widgets/restaurant_category_tabs.dart';
import '../../cart/cart_replace.dart';
import '../../cart/providers/cart_provider.dart';
import '../providers/dish_categories_provider.dart';
import '../providers/restaurants_provider.dart';

/// Same order as the ready-meals category carousel.
int _dishCategoryRank(
  RestaurantCategoryModel category,
  Map<String, int> orderById,
) {
  final fromControl = orderById[category.id];
  if (fromControl != null) return fromControl;
  return category.sortOrder ?? 0;
}

List<RestaurantCategoryModel> _categoriesInControlOrder(
  List<RestaurantCategoryModel> categories,
  List<DishCategoryModel>? controlOrder,
) {
  final orderById = <String, int>{};
  if (controlOrder != null) {
    for (var i = 0; i < controlOrder.length; i++) {
      final category = controlOrder[i];
      orderById[category.id] = category.sortOrder ?? i;
    }
  }
  final sorted = [...categories];
  sorted.sort((a, b) {
    final byOrder = _dishCategoryRank(a, orderById)
        .compareTo(_dishCategoryRank(b, orderById));
    if (byOrder != 0) return byOrder;
    return a.name.compareTo(b.name);
  });
  return sorted;
}

List<ProductModel> _productsInCategoryOrder(
  List<ProductModel> products,
  List<RestaurantCategoryModel> categories,
) {
  final rank = <String, int>{};
  for (var i = 0; i < categories.length; i++) {
    rank[categories[i].id] = i;
  }
  final indexes = <int>[for (var i = 0; i < products.length; i++) i];
  indexes.sort((a, b) {
    final left = rank[products[a].categoryId] ?? 1000000;
    final right = rank[products[b].categoryId] ?? 1000000;
    if (left != right) return left.compareTo(right);
    return a.compareTo(b);
  });
  return [for (final index in indexes) products[index]];
}

class RestaurantDetailScreen extends ConsumerStatefulWidget {
  const RestaurantDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends ConsumerState<RestaurantDetailScreen> {
  String _activeCategoryId = 'all';

  @override
  Widget build(BuildContext context) {
    final restaurant = ref.watch(restaurantDetailProvider(widget.slug));

    return restaurant.when(
      data: (r) => _RestaurantDetailBody(
        restaurant: r,
        activeCategoryId: _activeCategoryId,
        onCategoryChanged: (id) => setState(() => _activeCategoryId = id),
      ),
      loading: () => const Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('$e')),
      ),
    );
  }
}

class _RestaurantDetailBody extends ConsumerStatefulWidget {
  const _RestaurantDetailBody({
    required this.restaurant,
    required this.activeCategoryId,
    required this.onCategoryChanged,
  });

  final RestaurantModel restaurant;
  final String activeCategoryId;
  final ValueChanged<String> onCategoryChanged;

  @override
  ConsumerState<_RestaurantDetailBody> createState() =>
      _RestaurantDetailBodyState();
}

class _RestaurantDetailBodyState extends ConsumerState<_RestaurantDetailBody> {
  final _searchController = TextEditingController();
  bool _searchOpen = false;
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductModel> _applySearch(List<ProductModel> products) {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return products;
    return products.where((p) => p.name.toLowerCase().contains(q)).toList();
  }

  List<ProductModel> _filterProducts(List<ProductModel> products) {
    final searched = _applySearch(products);
    if (widget.activeCategoryId == 'all') return searched;
    return searched
        .where((p) => p.categoryId == widget.activeCategoryId)
        .toList();
  }

  List<({RestaurantCategoryModel category, List<ProductModel> products})>
      _menuSections(
    List<ProductModel> products,
    List<RestaurantCategoryModel> categories,
  ) {
    final searched = _applySearch(products);
    return [
      for (final category in categories)
        (
          category: category,
          products:
              searched.where((p) => p.categoryId == category.id).toList(),
        ),
    ].where((section) => section.products.isNotEmpty).toList();
  }

  List<BannerModel> _restaurantBanners(List<BannerModel> all) {
    return all
        .where((b) => b.restaurantId == widget.restaurant.id)
        .where((b) => resolveImageUrl(b.imageUrl) != null)
        .toList()
      ..sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;
    final embedded = restaurant.products;
    final productsAsync = ref.watch(restaurantProductsProvider(restaurant.id));
    final bannersAsync = ref.watch(bannersProvider);
    final controlCategories =
        ref.watch(dishCategoriesProvider).valueOrNull;
    final categories = _categoriesInControlOrder(
      restaurant.categories ?? [],
      controlCategories,
    );
    final allProducts = _productsInCategoryOrder(
      menuProductsWithChoices(
        embedded ?? const <ProductModel>[],
        productsAsync.valueOrNull,
      ),
      categories,
    );
    final products = _filterProducts(allProducts);
    final menuSections = widget.activeCategoryId == 'all'
        ? _menuSections(allProducts, categories)
        : null;
    final closed = restaurant.isOpen == false;
    final restaurantBanners =
        _restaurantBanners(bannersAsync.valueOrNull ?? const []);
    final emptyLabel =
        _search.trim().isNotEmpty ? AppStrings.searchNoResults : AppStrings.menuEmpty;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => context.pop(),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            restaurant.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(fontSize: 22),
                          ),
                        ),
                        CircleIconButton(
                          icon: Icons.search_rounded,
                          onTap: () => setState(() {
                            _searchOpen = !_searchOpen;
                            if (!_searchOpen) {
                              _search = '';
                              _searchController.clear();
                            }
                          }),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        PlaceFavoriteButton(businessId: restaurant.id),
                      ],
                    ),
                    if (closed) ...[
                      const SizedBox(height: AppSpacing.md),
                      const BusinessAvailabilityBanner(isOpen: false),
                    ],
                    if (_searchOpen) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _searchController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: AppStrings.searchInMenu(restaurant.name),
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                const BorderSide(color: Color(0xFFE4E4E7)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                const BorderSide(color: Color(0xFFE4E4E7)),
                          ),
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                    ],
                    if (restaurantBanners.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        height: 160,
                        child: BannerSlotCarousel(
                          banners: restaurantBanners,
                          tall: true,
                        ),
                      ),
                    ],
                    if (categories.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      RestaurantCategoryTabs(
                        categories: categories,
                        activeId: widget.activeCategoryId,
                        onChanged: widget.onCategoryChanged,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
            if (products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    emptyLabel,
                    style: AppTypography.bodySmall,
                  ),
                ),
              )
            else if (menuSections != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  96,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, sectionIndex) {
                      final section = menuSections[sectionIndex];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: sectionIndex == menuSections.length - 1 ? 0 : AppSpacing.xl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              section.category.name,
                              style: AppTypography.title.copyWith(fontSize: 18),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ..._menuRows(section.products, closed),
                          ],
                        ),
                      );
                    },
                    childCount: menuSections.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  96,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(_menuRows(products, closed)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _menuCard(ProductModel p, bool closed) {
    final qty = ref.watch(
      cartProvider.select(
        (items) => items.where((i) => i.productId == p.id).fold(0, (s, i) => s + i.quantity),
      ),
    );
    return MenuProductCard(
      product: p,
      quantity: qty,
      disabled: closed,
      businessId: widget.restaurant.id,
      onAdd: () => _add(ref, p),
      onRemove: () => ref.read(cartProvider.notifier).decrement(p.id),
      onOpenDetails: _canOpenDetails(p) ? () => _openDetails(ref, p) : null,
    );
  }

  List<Widget> _menuRows(List<ProductModel> products, bool closed) {
    final rows = <Widget>[];
    for (var i = 0; i < products.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      final right = i + 1 < products.length ? _menuCard(products[i + 1], closed) : const SizedBox.shrink();
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _menuCard(products[i], closed)),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        ),
      );
    }
    return rows;
  }

  bool _canOpenDetails(ProductModel p) {
    if (p.sizes.length >= 2) return true;
    final note = p.description?.trim();
    return note != null && note.isNotEmpty;
  }

  Future<void> _openDetails(WidgetRef ref, ProductModel p) async {
    if (!await confirmCartForBusiness(context, ref, widget.restaurant.id)) return;
    if (!mounted) return;
    if (p.sizes.length >= 2) {
      _add(ref, p, alreadyConfirmed: true);
      return;
    }
    openProductInfoSheet(
      context: context,
      product: p,
      disabled: widget.restaurant.isOpen == false,
      onAdd: (quantity) {
        ref.read(cartProvider.notifier).addItem(
              productId: p.id,
              name: p.name,
              price: p.price,
              qty: quantity,
              businessId: widget.restaurant.id,
              businessName: widget.restaurant.name,
            );
      },
    );
  }

  Future<void> _add(WidgetRef ref, ProductModel p, {bool alreadyConfirmed = false}) async {
    if (!alreadyConfirmed) {
      if (!await confirmCartForBusiness(context, ref, widget.restaurant.id)) return;
      if (!mounted) return;
    }
    if (p.sizes.length >= 2) {
      openProductSizeSheet(
        context: context,
        product: p,
        onAdd: (size, quantity) {
          ref.read(cartProvider.notifier).addItem(
                productId: p.id,
                sizeId: size.id,
                name: '${p.name}, ${size.label}',
                price: size.price,
                qty: quantity,
                businessId: widget.restaurant.id,
                businessName: widget.restaurant.name,
              );
        },
      );
      return;
    }
    ref.read(cartProvider.notifier).addItem(
          productId: p.id,
          name: p.name,
          price: p.price,
          businessId: widget.restaurant.id,
          businessName: widget.restaurant.name,
        );
  }
}


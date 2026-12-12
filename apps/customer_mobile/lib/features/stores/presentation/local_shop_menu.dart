import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/menu_product_card.dart';
import '../../../shared/widgets/product_info_sheet.dart';
import '../../../shared/widgets/product_size_sheet.dart';
import '../../../shared/widgets/restaurant_category_tabs.dart';
import '../../cart/cart_replace.dart';
import '../../cart/providers/cart_provider.dart';
import '../../restaurants/providers/restaurants_provider.dart';

/// Local shop menu. Same cards as a restaurant, without search.
class LocalShopMenu extends ConsumerStatefulWidget {
  const LocalShopMenu({super.key, required this.business});

  final RestaurantModel business;

  @override
  ConsumerState<LocalShopMenu> createState() => _LocalShopMenuState();
}

class _LocalShopMenuState extends ConsumerState<LocalShopMenu> {
  String _activeCategoryId = 'all';

  List<RestaurantCategoryModel> _sortedCategories() {
    final categories = [...(widget.business.categories ?? const <RestaurantCategoryModel>[])];
    categories.sort((a, b) {
      final byOrder = (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0);
      if (byOrder != 0) return byOrder;
      return a.name.compareTo(b.name);
    });
    return categories;
  }

  List<ProductModel> _productsFor(
    List<ProductModel> products,
    List<RestaurantCategoryModel> categories,
  ) {
    if (categories.length < 2 || _activeCategoryId == 'all') return products;
    return products.where((p) => p.categoryId == _activeCategoryId).toList();
  }

  @override
  Widget build(BuildContext context) {
    final business = widget.business;
    final embedded = business.products;
    final productsAsync = embedded != null
        ? null
        : ref.watch(restaurantProductsProvider(business.id));
    final allProducts = embedded ?? productsAsync?.value ?? const <ProductModel>[];
    final categories = _sortedCategories();
    final showChips = categories.length >= 2;
    final products = _productsFor(allProducts, categories);
    final closed = business.isOpen == false;
    final note = business.description?.trim();
    final cartCount = ref.watch(
      cartProvider.select((items) => items.fold(0, (sum, item) => sum + item.quantity)),
    );

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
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
                          children: [
                            CircleIconButton(
                              icon: Icons.arrow_back_rounded,
                              onTap: () => context.pop(),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                business.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title.copyWith(fontSize: 22),
                              ),
                            ),
                          ],
                        ),
                        if (note != null && note.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (closed) ...[
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.deliveryTimeEnded,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (showChips) ...[
                          const SizedBox(height: AppSpacing.lg),
                          RestaurantCategoryTabs(
                            categories: categories,
                            activeId: _activeCategoryId,
                            onChanged: (id) => setState(() => _activeCategoryId = id),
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
                        AppStrings.menuEmpty,
                        style: AppTypography.bodySmall,
                      ),
                    ),
                  )
                else if (showChips && _activeCategoryId == 'all')
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      96,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(_sections(products, categories, closed)),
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
            if (cartCount > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Center(
                  child: Material(
                    color: const Color(0xFF27272A),
                    borderRadius: BorderRadius.circular(999),
                    elevation: 8,
                    shadowColor: Colors.black38,
                    child: InkWell(
                      onTap: () => context.go(AppRoutes.cart),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              size: 20,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppStrings.cartFab(cartCount),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(
    List<ProductModel> products,
    List<RestaurantCategoryModel> categories,
    bool closed,
  ) {
    final blocks = <Widget>[];
    for (final category in categories) {
      final items = products.where((p) => p.categoryId == category.id).toList();
      if (items.isEmpty) continue;
      if (blocks.isNotEmpty) blocks.add(const SizedBox(height: AppSpacing.xl));
      blocks.add(
        Text(
          category.name,
          style: AppTypography.title.copyWith(fontSize: 18),
        ),
      );
      blocks.add(const SizedBox(height: AppSpacing.md));
      blocks.addAll(_menuRows(items, closed));
    }
    final loose = products.where((p) => p.categoryId == null || p.categoryId!.isEmpty).toList();
    if (loose.isNotEmpty) {
      if (blocks.isNotEmpty) blocks.add(const SizedBox(height: AppSpacing.xl));
      blocks.addAll(_menuRows(loose, closed));
    }
    return blocks;
  }

  List<Widget> _menuRows(List<ProductModel> products, bool closed) {
    final rows = <Widget>[];
    for (var i = 0; i < products.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      final right = i + 1 < products.length
          ? _menuCard(products[i + 1], closed)
          : const SizedBox.shrink();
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

  Widget _menuCard(ProductModel product, bool closed) {
    final qty = ref.watch(
      cartProvider.select(
        (items) => items.where((i) => i.productId == product.id).fold(0, (s, i) => s + i.quantity),
      ),
    );
    return MenuProductCard(
      product: product,
      quantity: qty,
      disabled: closed,
      businessId: widget.business.id,
      onAdd: () => _add(product),
      onRemove: () => ref.read(cartProvider.notifier).decrement(product.id),
      onOpenDetails: _canOpenDetails(product) ? () => _openDetails(product) : null,
    );
  }

  bool _canOpenDetails(ProductModel product) {
    if (product.sizes.length >= 2) return true;
    final note = product.description?.trim();
    return note != null && note.isNotEmpty;
  }

  Future<void> _openDetails(ProductModel product) async {
    if (!await confirmCartForBusiness(context, ref, widget.business.id)) return;
    if (!mounted) return;
    if (product.sizes.length >= 2) {
      _add(product, alreadyConfirmed: true);
      return;
    }
    openProductInfoSheet(
      context: context,
      product: product,
      disabled: widget.business.isOpen == false,
      onAdd: (quantity) {
        ref.read(cartProvider.notifier).addItem(
              productId: product.id,
              name: product.name,
              price: product.price,
              qty: quantity,
              businessId: widget.business.id,
              businessName: widget.business.name,
            );
      },
    );
  }

  Future<void> _add(ProductModel product, {bool alreadyConfirmed = false}) async {
    if (!alreadyConfirmed) {
      if (!await confirmCartForBusiness(context, ref, widget.business.id)) return;
      if (!mounted) return;
    }
    if (product.sizes.length >= 2) {
      openProductSizeSheet(
        context: context,
        product: product,
        onAdd: (size, quantity) {
          ref.read(cartProvider.notifier).addItem(
                productId: product.id,
                sizeId: size.id,
                name: '${product.name}, ${size.label}',
                price: size.price,
                qty: quantity,
                businessId: widget.business.id,
                businessName: widget.business.name,
              );
        },
      );
      return;
    }
    ref.read(cartProvider.notifier).addItem(
          productId: product.id,
          name: product.name,
          price: product.price,
          businessId: widget.business.id,
          businessName: widget.business.name,
        );
  }
}

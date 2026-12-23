import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/safe_area_padding.dart';
import '../../../shared/models/product_model.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/food_app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/screen_header.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../restaurant/data/restaurant_repository.dart';
import '../data/categories_repository.dart';
import '../data/products_repository.dart';
import '../../../shared/models/category_model.dart';
import 'product_form_screen.dart';

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key, this.restaurantId});

  /// When set, manager edits menu for this restaurant.
  final String? restaurantId;

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  String? _actingId;

  @override
  Widget build(BuildContext context) {
    final mine = widget.restaurantId == null ? ref.watch(_myRestaurantProvider) : null;
    final businessId = widget.restaurantId ?? mine?.valueOrNull?.id;
    final products = ref.watch(_productsProvider(businessId));
    final managed = widget.restaurantId != null
        ? ref.watch(_managedRestaurantProvider(businessId)).valueOrNull
        : mine?.valueOrNull;
    final isStore = managed?.isStore ?? false;
    final isLocalShop = managed?.isLocalShop ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.restaurantId != null
          ? AppBar(title: const Text(AppStrings.menu))
          : null,
      floatingActionButton: businessId != null
          ? FloatingActionButton.extended(
              onPressed: () => _openProductForm(
                businessId,
                isStore: isStore,
                isLocalShop: isLocalShop,
              ),
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.addProduct),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_productsProvider(businessId));
          ref.invalidate(_myRestaurantProvider);
          ref.invalidate(_managedRestaurantProvider(businessId));
          ref.invalidate(_shopCategoriesProvider(businessId));
        },
        child: ListView(
          padding: scrollFabPadding(context),
          children: [
            if (widget.restaurantId == null)
              const ScreenHeader(
                title: AppStrings.menu,
                subtitle: AppStrings.menuSubtitle,
              ),
            if (businessId != null && isLocalShop)
              _LocalShopCategories(businessId: businessId),
            if (businessId != null && isStore && !isLocalShop)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                child: FoodAppButton(
                  label: AppStrings.sharedCatalog,
                  variant: FoodAppButtonVariant.secondary,
                  onPressed: () => context.push(AppRoutes.ownerOffers),
                ),
              ),
            if (widget.restaurantId == null && mine != null && mine.isLoading)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (widget.restaurantId == null && mine != null && mine.hasError)
              ErrorState(
                message: ApiException.formatError(mine.error!),
                onRetry: () => ref.invalidate(_myRestaurantProvider),
              )
            else if (businessId == null)
              const EmptyState(
                icon: Icons.restaurant_menu_outlined,
                title: AppStrings.noProducts,
              )
            else
              products.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => ErrorState(
                  message: ApiException.formatError(e),
                  onRetry: () => ref.invalidate(_productsProvider(businessId)),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.restaurant_menu_outlined,
                      title: AppStrings.noProducts,
                      subtitle: 'Birinchi mahsulotni qo\'shing',
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      children: list
                          .map(
                            (p) => _ProductTile(
                              product: p,
                              isLoading: _actingId == p.id,
                              onEdit: () => _openProductForm(
                                businessId,
                                isStore: isStore,
                                isLocalShop: isLocalShop,
                                existing: p,
                              ),
                              onToggle: () => _toggleAvailability(p, businessId, isStore),
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openProductForm(
    String businessId, {
    required bool isStore,
    bool isLocalShop = false,
    ProductModel? existing,
  }) async {
    final saved = await context.push<bool>(
      AppRoutes.productForm,
      extra: ProductFormArgs(
        businessId: businessId,
        existing: existing,
        isStore: isStore,
        isLocalShop: isLocalShop,
      ),
    );
    if (saved == true && mounted) {
      ref.invalidate(_productsProvider(businessId));
    }
  }

  Future<void> _toggleAvailability(
    ProductModel product,
    String businessId,
    bool isStore,
  ) async {
    final id = product.id;
    if (id == null) return;
    setState(() => _actingId = id);
    try {
      await ref.read(productsRepositoryProvider).updateProduct(
            ProductModel(
              id: id,
              name: product.name,
              price: product.price,
              comparePrice: product.comparePrice,
              description: product.description,
              isAvailable: !product.isAvailable,
              dishCategoryId: product.dishCategoryId,
              productCategoryId: product.productCategoryId,
              slug: product.slug,
              saleUnit: product.saleUnit,
              saleGrams: product.saleGrams,
            ),
            isStore: isStore,
          );
      ref.invalidate(_productsProvider(businessId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.formatError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _actingId = null);
    }
  }

}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.isLoading,
    required this.onEdit,
    required this.onToggle,
  });

  final ProductModel product;
  final bool isLoading;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.subtitle,
            ),
          ),
          if (isLoading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else ...[
            Switch(
              value: product.isAvailable,
              onChanged: (_) => onToggle(),
              activeTrackColor: AppColors.primarySoft,
              activeColor: AppColors.primary,
            ),
            IconButton(
              onPressed: onEdit,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined),
              tooltip: AppStrings.editProduct,
            ),
          ],
        ],
      ),
    );
  }
}

final _myRestaurantProvider = FutureProvider.autoDispose<RestaurantModel?>((ref) async {
  return ref.watch(restaurantRepositoryProvider).fetchMyRestaurant();
});

final _managedRestaurantProvider =
    FutureProvider.autoDispose.family<RestaurantModel?, String?>((ref, businessId) async {
  if (businessId == null) return null;
  return ref.watch(restaurantRepositoryProvider).fetchRestaurant(businessId);
});

final _shopCategoriesProvider =
    FutureProvider.autoDispose.family<List<CategoryModel>, String?>((ref, businessId) async {
  if (businessId == null) return [];
  return ref.watch(categoriesRepositoryProvider).fetchForBusiness(businessId);
});

class _LocalShopCategories extends ConsumerWidget {
  const _LocalShopCategories({required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(_shopCategoriesProvider(businessId));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.shopCategories, style: AppTypography.subtitle),
          const SizedBox(height: AppSpacing.sm),
          FoodAppButton(
            label: AppStrings.addShopCategory,
            variant: FoodAppButtonVariant.secondary,
            onPressed: () => _addCategory(context, ref),
          ),
          const SizedBox(height: AppSpacing.sm),
          cats.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(
              ApiException.formatError(e),
              style: AppTypography.caption.copyWith(color: AppColors.danger),
            ),
            data: (list) {
              if (list.isEmpty) {
                return Text(
                  AppStrings.shopCategoriesEmpty,
                  style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    AppCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(list[i].name, style: AppTypography.subtitle),
                          ),
                          IconButton(
                            tooltip: AppStrings.moveShopCategoryUp,
                            visualDensity: VisualDensity.compact,
                            onPressed: i == 0
                                ? null
                                : () => _moveCategory(context, ref, list, i, i - 1),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: AppStrings.moveShopCategoryDown,
                            visualDensity: VisualDensity.compact,
                            onPressed: i == list.length - 1
                                ? null
                                : () => _moveCategory(context, ref, list, i, i + 1),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                          IconButton(
                            tooltip: AppStrings.editShopCategory,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _editCategory(context, ref, list[i]),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: AppStrings.deleteShopCategory,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _deleteCategory(context, ref, list[i]),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addCategory(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.addShopCategory),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: AppStrings.shopCategoryName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text(AppStrings.add),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name.length < 2) return;
    try {
      final current = ref.read(_shopCategoriesProvider(businessId)).valueOrNull ?? [];
      await ref.read(categoriesRepositoryProvider).createShopCategory(
            businessId: businessId,
            name: name,
            slug: shopCategorySlug(name),
            sortOrder: current.length,
          );
      ref.invalidate(_shopCategoriesProvider(businessId));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.formatError(e))),
      );
    }
  }

  Future<void> _editCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) async {
    final controller = TextEditingController(text: category.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.editShopCategory),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: AppStrings.shopCategoryName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text(AppStrings.save),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name.length < 2 || name == category.name) return;
    try {
      await ref.read(categoriesRepositoryProvider).updateShopCategory(
            id: category.id,
            name: name,
          );
      ref.invalidate(_shopCategoriesProvider(businessId));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.formatError(e))),
      );
    }
  }

  Future<void> _moveCategory(
    BuildContext context,
    WidgetRef ref,
    List<CategoryModel> list,
    int from,
    int to,
  ) async {
    final next = [...list];
    final item = next.removeAt(from);
    next.insert(to, item);
    try {
      final repo = ref.read(categoriesRepositoryProvider);
      for (var i = 0; i < next.length; i++) {
        if (next[i].sortOrder != i) {
          await repo.updateShopCategory(id: next[i].id, sortOrder: i);
        }
      }
      ref.invalidate(_shopCategoriesProvider(businessId));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.formatError(e))),
      );
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.deleteShopCategory),
          content: const Text(AppStrings.deleteShopCategoryConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(AppStrings.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await ref.read(categoriesRepositoryProvider).deleteShopCategory(category.id);
      ref.invalidate(_shopCategoriesProvider(businessId));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.formatError(e))),
      );
    }
  }
}

final _productsProvider = FutureProvider.autoDispose.family<List<ProductModel>, String?>(
  (ref, businessId) async {
    if (businessId == null) return [];
    return ref.watch(productsRepositoryProvider).fetchProducts(businessId: businessId);
  },
);

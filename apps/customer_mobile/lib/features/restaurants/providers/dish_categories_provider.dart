import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/json_cache.dart';
import '../../../shared/models/dish_category_model.dart';
import '../data/dish_categories_repository.dart';

final dishCategoriesProvider =
    AsyncNotifierProvider<DishCategoriesNotifier, List<DishCategoryModel>>(
  DishCategoriesNotifier.new,
);

class DishCategoriesNotifier extends AsyncNotifier<List<DishCategoryModel>> {
  @override
  Future<List<DishCategoryModel>> build() {
    final repo = ref.watch(dishCategoriesRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedCategories(),
      load: repo.fetchCategories,
      publish: (value) => state = AsyncData(value),
    );
  }
}

final categoryProductsProvider = FutureProvider.family<List<CategoryProductModel>, String>((ref, slug) {
  return ref.watch(dishCategoriesRepositoryProvider).fetchProductsByCategory(slug);
});

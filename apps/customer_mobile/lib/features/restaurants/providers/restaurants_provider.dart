import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/json_cache.dart';
import '../../../shared/models/banner_model.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../cities/providers/selected_city_provider.dart';
import '../data/restaurants_repository.dart';

final bannersProvider =
    AsyncNotifierProvider.autoDispose<BannersNotifier, List<BannerModel>>(
  BannersNotifier.new,
);

class BannersNotifier extends AutoDisposeAsyncNotifier<List<BannerModel>> {
  @override
  Future<List<BannerModel>> build() {
    final citySlug = ref.watch(selectedCitySlugProvider);
    final repo = ref.watch(restaurantsRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedBanners(citySlug: citySlug),
      load: () => repo.fetchBanners(citySlug: citySlug),
      publish: (value) => state = AsyncData(value),
    );
  }
}

final restaurantsListProvider = AsyncNotifierProvider.autoDispose
    .family<RestaurantsListNotifier, List<RestaurantModel>, String?>(
  RestaurantsListNotifier.new,
);

class RestaurantsListNotifier
    extends AutoDisposeFamilyAsyncNotifier<List<RestaurantModel>, String?> {
  @override
  Future<List<RestaurantModel>> build(String? search) {
    final citySlug = ref.watch(selectedCitySlugProvider);
    final repo = ref.watch(restaurantsRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedRestaurants(search: search, citySlug: citySlug),
      load: () => repo.fetchRestaurants(search: search, citySlug: citySlug),
      publish: (value) => state = AsyncData(value),
    );
  }
}

final restaurantDetailProvider = AsyncNotifierProvider.autoDispose
    .family<RestaurantDetailNotifier, RestaurantModel, String>(
  RestaurantDetailNotifier.new,
);

class RestaurantDetailNotifier
    extends AutoDisposeFamilyAsyncNotifier<RestaurantModel, String> {
  @override
  Future<RestaurantModel> build(String slug) {
    final repo = ref.watch(restaurantsRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedRestaurant(slug),
      load: () => repo.fetchRestaurantDetail(slug),
      publish: (value) => state = AsyncData(value),
    );
  }
}

final restaurantProductsProvider = AsyncNotifierProvider.autoDispose
    .family<RestaurantProductsNotifier, List<ProductModel>, String>(
  RestaurantProductsNotifier.new,
);

class RestaurantProductsNotifier
    extends AutoDisposeFamilyAsyncNotifier<List<ProductModel>, String> {
  @override
  Future<List<ProductModel>> build(String restaurantId) {
    final repo = ref.watch(restaurantsRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedProducts(restaurantId),
      load: () => repo.fetchProducts(restaurantId),
      publish: (value) => state = AsyncData(value),
    );
  }
}

final uniqueShopsProvider =
    FutureProvider.autoDispose<List<RestaurantModel>>((ref) {
  final citySlug = ref.watch(selectedCitySlugProvider);
  return ref.watch(restaurantsRepositoryProvider).fetchUniqueShops(
        citySlug: citySlug,
      );
});

final dishSearchProvider =
    FutureProvider.autoDispose.family<List<DishSearchHit>, String>((ref, query) {
  final citySlug = ref.watch(selectedCitySlugProvider);
  return ref.watch(restaurantsRepositoryProvider).searchDishes(
        query,
        citySlug: citySlug,
      );
});

final categoryDishesProvider =
    FutureProvider.autoDispose.family<List<DishSearchHit>, String>((ref, slug) {
  final citySlug = ref.watch(selectedCitySlugProvider);
  return ref.watch(restaurantsRepositoryProvider).fetchDishesByCategory(
        slug,
        citySlug: citySlug,
      );
});

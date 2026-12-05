import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/banner_model.dart';
import '../../../shared/models/restaurant_model.dart';
import '../../cities/providers/selected_city_provider.dart';
import '../data/restaurants_repository.dart';

final bannersProvider = FutureProvider.autoDispose<List<BannerModel>>((ref) {
  final citySlug = ref.watch(selectedCitySlugProvider);
  return ref.watch(restaurantsRepositoryProvider).fetchBanners(citySlug: citySlug);
});

final restaurantsListProvider =
    FutureProvider.autoDispose.family<List<RestaurantModel>, String?>(
  (ref, search) {
    final citySlug = ref.watch(selectedCitySlugProvider);
    return ref.watch(restaurantsRepositoryProvider).fetchRestaurants(
          search: search,
          citySlug: citySlug,
        );
  },
);

final restaurantDetailProvider =
    FutureProvider.autoDispose.family<RestaurantModel, String>((ref, slug) {
  return ref.watch(restaurantsRepositoryProvider).fetchRestaurantDetail(slug);
});

final restaurantProductsProvider =
    FutureProvider.autoDispose.family<List<ProductModel>, String>(
  (ref, restaurantId) {
    return ref.watch(restaurantsRepositoryProvider).fetchProducts(restaurantId);
  },
);

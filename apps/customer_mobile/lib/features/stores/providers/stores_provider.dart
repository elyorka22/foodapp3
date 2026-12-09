import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/json_cache.dart';
import '../../../shared/models/business_model.dart';
import '../../cities/providers/selected_city_provider.dart';
import '../data/stores_repository.dart';

class StoresQuery {
  const StoresQuery({this.search, this.typeSlug});
  final String? search;
  final String? typeSlug;

  @override
  bool operator ==(Object other) =>
      other is StoresQuery && other.search == search && other.typeSlug == typeSlug;

  @override
  int get hashCode => Object.hash(search, typeSlug);
}

final businessTypesProvider =
    AsyncNotifierProvider.autoDispose<BusinessTypesNotifier, List<BusinessTypeModel>>(
  BusinessTypesNotifier.new,
);

class BusinessTypesNotifier extends AutoDisposeAsyncNotifier<List<BusinessTypeModel>> {
  @override
  Future<List<BusinessTypeModel>> build() {
    final repo = ref.watch(storesRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedBusinessTypes(),
      load: repo.fetchBusinessTypes,
      publish: (value) => state = AsyncData(value),
    );
  }
}

final storesListProvider = AsyncNotifierProvider.autoDispose
    .family<StoresListNotifier, List<BusinessModel>, StoresQuery>(
  StoresListNotifier.new,
);

class StoresListNotifier
    extends AutoDisposeFamilyAsyncNotifier<List<BusinessModel>, StoresQuery> {
  @override
  Future<List<BusinessModel>> build(StoresQuery query) {
    final citySlug = ref.watch(selectedCitySlugProvider);
    final repo = ref.watch(storesRepositoryProvider);
    return showCachedThenRefresh(
      cached: repo.cachedStores(
        search: query.search,
        typeSlug: query.typeSlug,
        citySlug: citySlug,
      ),
      load: () => repo.fetchStores(
        search: query.search,
        typeSlug: query.typeSlug,
        citySlug: citySlug,
      ),
      publish: (value) => state = AsyncData(value),
    );
  }
}

final storeDetailProvider =
    FutureProvider.autoDispose.family<BusinessModel, String>((ref, slug) {
  return ref.watch(storesRepositoryProvider).fetchStoreDetail(slug);
});

/// Grocery stores for the home shops carousel (matches web).
final homeFeaturedStoresProvider =
    FutureProvider.autoDispose<List<BusinessModel>>((ref) {
  final citySlug = ref.watch(selectedCitySlugProvider);
  return ref.watch(storesRepositoryProvider).fetchStores(
        citySlug: citySlug,
        typeSlug: 'grocery',
      );
});

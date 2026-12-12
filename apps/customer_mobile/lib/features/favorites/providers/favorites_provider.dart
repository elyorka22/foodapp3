import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/favorites_repository.dart';

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<FavoriteItem>>(
  FavoritesNotifier.new,
);

class FavoritesNotifier extends AsyncNotifier<List<FavoriteItem>> {
  @override
  Future<List<FavoriteItem>> build() async {
    final user = await ref.watch(authStateProvider.future);
    if (user == null) return [];
    return ref.read(favoritesRepositoryProvider).list();
  }

  bool contains(String productId) {
    final items = state.valueOrNull ?? [];
    return items.any((item) => item.productId == productId);
  }

  Future<void> toggle({
    required String productId,
    required String businessId,
  }) async {
    final current = List<FavoriteItem>.from(state.valueOrNull ?? []);
    final exists = current.any((item) => item.productId == productId);
    if (exists) {
      state = AsyncData(
        current.where((item) => item.productId != productId).toList(),
      );
      try {
        await ref.read(favoritesRepositoryProvider).remove(productId);
      } catch (error) {
        state = AsyncData(current);
        rethrow;
      }
      return;
    }

    await ref.read(favoritesRepositoryProvider).add(
          productId: productId,
          businessId: businessId,
        );
    ref.invalidateSelf();
    await future;
  }

  Future<void> togglePlace(String businessId) async {
    final current = List<FavoriteItem>.from(state.valueOrNull ?? []);
    final exists = current.any((item) => item.isPlace && item.businessId == businessId);
    if (exists) {
      state = AsyncData(
        current.where((item) => !(item.isPlace && item.businessId == businessId)).toList(),
      );
      try {
        await ref.read(favoritesRepositoryProvider).removePlace(businessId);
      } catch (error) {
        state = AsyncData(current);
        rethrow;
      }
      return;
    }
    await ref.read(favoritesRepositoryProvider).addPlace(businessId);
    ref.invalidateSelf();
    await future;
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/storage_providers.dart';
import '../models/city_model.dart';
import 'cities_provider.dart';

const _selectedCitySlugKey = 'selected_city_slug';
const _selectedCityNameKey = 'selected_city_name';

final selectedCitySlugProvider =
    NotifierProvider<SelectedCitySlugNotifier, String?>(SelectedCitySlugNotifier.new);

class SelectedCitySlugNotifier extends Notifier<String?> {
  @override
  String? build() {
    return ref.read(sharedPreferencesProvider).getString(_selectedCitySlugKey);
  }

  Future<void> selectSlug(String slug) async {
    await ref.read(sharedPreferencesProvider).setString(_selectedCitySlugKey, slug);
    state = slug;
  }

  Future<void> remember(CityModel city) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_selectedCitySlugKey, city.slug);
    await prefs.setString(_selectedCityNameKey, city.name);
    state = city.slug;
    ref.invalidate(selectedCityNameProvider);
  }
}

final selectedCityNameProvider = Provider<String?>((ref) {
  return ref.watch(sharedPreferencesProvider).getString(_selectedCityNameKey);
});

final selectedCityProvider = Provider<CityModel?>((ref) {
  final cities = ref.watch(citiesProvider).valueOrNull;
  final storedSlug = ref.watch(selectedCitySlugProvider);
  final storedName = ref.watch(selectedCityNameProvider);

  if (cities != null && cities.isNotEmpty) {
    if (storedSlug != null) {
      for (final city in cities) {
        if (city.slug == storedSlug) return city;
      }
    }
    for (final city in cities) {
      if (city.isDefault) return city;
    }
    return cities.first;
  }

  if (storedSlug != null && storedName != null && storedName.trim().isNotEmpty) {
    return CityModel(
      id: '',
      name: storedName,
      slug: storedSlug,
      isDefault: false,
    );
  }
  return null;
});

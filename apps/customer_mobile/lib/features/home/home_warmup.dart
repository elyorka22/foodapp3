import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/public_settings_provider.dart';
import '../cities/providers/cities_provider.dart';
import '../restaurants/providers/restaurants_provider.dart';
import '../stores/providers/stores_provider.dart';

/// Starts the home requests while the splash is still on screen.
final homeWarmupProvider = Provider<void>((ref) {
  ref.watch(publicSettingsProvider);
  ref.watch(businessTypesProvider);
  ref.watch(bannersProvider);
  ref.watch(restaurantsListProvider(null));
  ref.watch(storesListProvider(const StoresQuery(typeSlug: 'flowers')));
  ref.watch(storesListProvider(const StoresQuery(typeSlug: 'local')));
  ref.watch(citiesProvider);
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../cities/providers/city_services_provider.dart';
import '../../../shared/models/business_model.dart';
import '../providers/stores_provider.dart';
import 'store_detail_screen.dart';
import 'store_type_directory_screen.dart';

/// `/stores/:slug` is either a service (pharmacy, grocery, …) or one shop.
/// A service opens its shop list. A shop opens its menu.
class StorePathScreen extends ConsumerWidget {
  const StorePathScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typesAsync = ref.watch(businessTypesProvider);
    final closed = ref.watch(cityServiceClosedProvider(slug));
    final types = typesAsync.valueOrNull;

    if (types == null && typesAsync.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F5F7),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isService(types ?? const <BusinessTypeModel>[], slug)) {
      if (closed) return const ServiceClosedPage();
      return StoreTypeDirectoryScreen(typeSlug: slug);
    }

    return StoreDetailScreen(slug: slug);
  }
}

bool _isService(List<BusinessTypeModel> types, String slug) {
  final key = slug.trim().toLowerCase();
  for (final type in types) {
    if (type.slug.toLowerCase() == key) return true;
  }
  return false;
}

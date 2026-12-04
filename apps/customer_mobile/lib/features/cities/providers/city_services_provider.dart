import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/dio_client.dart';
import 'selected_city_provider.dart';

class CityServiceAccess {
  const CityServiceAccess({
    required this.businessTypeId,
    required this.name,
    required this.slug,
    required this.isEnabled,
  });

  final String businessTypeId;
  final String name;
  final String slug;
  final bool isEnabled;
}

/// Services turned on or off for the city the customer selected.
final cityServicesProvider = FutureProvider<List<CityServiceAccess>>((ref) async {
  final city = ref.watch(selectedCityProvider);
  if (city == null) return const [];
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>('/cities/${city.id}/services');
  final raw = res.data;
  if (raw is! List) return const [];
  return raw.whereType<Map>().map((item) {
    final json = Map<String, dynamic>.from(item);
    return CityServiceAccess(
      businessTypeId: json['businessTypeId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }).toList();
});

/// True when this service slug is switched off in the selected city.
final cityServiceClosedProvider = Provider.family<bool, String>((ref, slug) {
  final key = slug.trim().toLowerCase();
  if (key.isEmpty) return false;
  final list = ref.watch(cityServicesProvider).valueOrNull;
  if (list == null) return false;
  for (final row in list) {
    if (row.slug.toLowerCase() == key) return !row.isEnabled;
  }
  return false;
});

void showServiceClosedDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      content: const Text(AppStrings.serviceUnavailableInCity),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

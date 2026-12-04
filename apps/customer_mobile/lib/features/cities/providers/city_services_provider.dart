import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
  final List<dynamic> rows;
  if (raw is List) {
    rows = raw;
  } else if (raw is Map && raw['data'] is List) {
    rows = raw['data'] as List;
  } else {
    return const [];
  }
  return rows.whereType<Map>().map((item) {
    final json = Map<String, dynamic>.from(item);
    return CityServiceAccess(
      businessTypeId: json['businessTypeId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      isEnabled: _readEnabled(json['isEnabled']),
    );
  }).toList();
});

bool _readEnabled(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final text = value.toLowerCase();
    return text != 'false' && text != '0';
  }
  return true;
}

/// Reads the city switches and says whether this service is off.
Future<bool> cityServiceIsClosed(WidgetRef ref, String slug) async {
  final key = slug.trim().toLowerCase();
  if (key.isEmpty) return false;
  try {
    final list = await ref.read(cityServicesProvider.future);
    for (final row in list) {
      if (row.slug.toLowerCase() == key) return !row.isEnabled;
    }
  } catch (_) {
    return false;
  }
  return false;
}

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

/// Page shown instead of an empty catalog when the service is off in this city.
class ServiceClosedPage extends StatelessWidget {
  const ServiceClosedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF18181B)),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 0, 0),
                child: Text(
                  AppStrings.serviceUnavailableInCity,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF18181B),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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

void showServiceClosedDialog(BuildContext context, {String? serviceName}) {
  final title = (serviceName ?? '').trim();
  showDialog<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (context) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                size: 30,
                color: Color(0xFF18181B),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title.isEmpty ? AppStrings.serviceUnavailableTitle : title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF18181B),
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              AppStrings.serviceUnavailableInCity,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFF71717A),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF18181B),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(AppStrings.serviceUnavailableOk),
              ),
            ),
          ],
        ),
      ),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF18181B)),
            ),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(32, 0, 32, 72),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: Icon(
                          Icons.location_off_rounded,
                          size: 30,
                          color: Color(0xFF18181B),
                        ),
                      ),
                    ),
                    SizedBox(height: 18),
                    Text(
                      AppStrings.serviceUnavailableTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF18181B),
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      AppStrings.serviceUnavailableInCity,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF71717A),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

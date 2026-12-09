import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';

final helpRequestsRepositoryProvider = Provider<HelpRequestsRepository>((ref) {
  return HelpRequestsRepository(ref.watch(dioProvider));
});

class HelpRequestItem {
  const HelpRequestItem({
    required this.id,
    required this.phone,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String phone;
  final String message;
  final String status;
  final String createdAt;

  bool get isDone => status == 'DONE';

  factory HelpRequestItem.fromJson(Map<String, dynamic> json) {
    return HelpRequestItem(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      status: json['status']?.toString() ?? 'NEW',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class HelpRequestsRepository {
  HelpRequestsRepository(this._dio);

  final Dio _dio;

  Future<List<HelpRequestItem>> list() async {
    final res = await _dio.get<Map<String, dynamic>>(ApiPaths.helpRequests);
    final raw = res.data?['items'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => HelpRequestItem.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  Future<void> markDone(String id) async {
    await _dio.patch<Map<String, dynamic>>(ApiPaths.helpRequestDone(id));
  }
}

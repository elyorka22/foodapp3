import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/network/dio_client.dart';

final helpRequestRepositoryProvider = Provider<HelpRequestRepository>((ref) {
  return HelpRequestRepository(ref.watch(dioProvider));
});

class HelpRequestRepository {
  HelpRequestRepository(this._dio);

  final Dio _dio;

  Future<void> send(String phone, String message) async {
    await _dio.post<Map<String, dynamic>>(
      ApiPaths.helpRequests,
      data: {'phone': phone, 'message': message},
    );
  }
}

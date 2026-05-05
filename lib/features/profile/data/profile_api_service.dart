import 'package:dio/dio.dart';

import 'profile_controller.dart';

class ProfileApiService {
  ProfileApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: const String.fromEnvironment('PROFILE_API_BASE_URL'),
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 30),
                headers: const {'Content-Type': 'application/json'},
              ),
            );

  final Dio _dio;

  bool get isConfigured => _dio.options.baseUrl.trim().isNotEmpty;

  Future<HealthProfileData> fetchProfile() async {
    if (!isConfigured) {
      throw Exception('Profile backend is not configured.');
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/profile');
      final payload = response.data ?? const <String, dynamic>{};
      return HealthProfileData.fromMap(payload);
    } on DioException catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  Future<void> pushProfile(HealthProfileData profile) async {
    if (!isConfigured) return;

    try {
      await _dio.post<Map<String, dynamic>>(
        '/api/profile',
        data: profile.toMap(),
      );
    } on DioException catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  String _friendlyError(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach the profile backend. Check PROFILE_API_BASE_URL and confirm the server is running.';
    }
    final data = error.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    return error.message ?? 'Unknown profile backend error.';
  }
}

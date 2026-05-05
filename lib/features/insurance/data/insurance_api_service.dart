import 'package:dio/dio.dart';

import '../domain/insurance_models.dart';

class InsuranceRemoteBundle {
  const InsuranceRemoteBundle({
    required this.policies,
    required this.claims,
    required this.documents,
    required this.alerts,
  });

  final List<InsurancePolicy> policies;
  final List<InsuranceClaim> claims;
  final List<InsuranceDocument> documents;
  final List<InsuranceAlert> alerts;
}

class InsuranceApiService {
  InsuranceApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: const String.fromEnvironment('INSURANCE_API_BASE_URL'),
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 30),
                headers: const {'Content-Type': 'application/json'},
              ),
            );

  final Dio _dio;

  bool get isConfigured => _dio.options.baseUrl.trim().isNotEmpty;

  Future<InsuranceRemoteBundle> fetchState() async {
    if (!isConfigured) {
      throw Exception('Insurance backend is not configured.');
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/insurance/state');
      final payload = response.data ?? const <String, dynamic>{};
      final data = Map<String, dynamic>.from((payload['data'] as Map?) ?? const <String, dynamic>{});

      final policies = ((data['policies'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((entry) => InsurancePolicy.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      final claims = ((data['claims'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((entry) => InsuranceClaim.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      final documents = ((data['documents'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((entry) => InsuranceDocument.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();
      final alerts = ((data['alerts'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((entry) => InsuranceAlert.fromMap(Map<dynamic, dynamic>.from(entry)))
          .toList();

      return InsuranceRemoteBundle(
        policies: policies,
        claims: claims,
        documents: documents,
        alerts: alerts,
      );
    } on DioException catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  Future<void> pushState({
    required List<InsurancePolicy> policies,
    required List<InsuranceClaim> claims,
    required List<InsuranceDocument> documents,
    required List<InsuranceAlert> alerts,
  }) async {
    if (!isConfigured) return;
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/insurance/state',
        data: <String, dynamic>{
          'policies': policies.map((item) => item.toMap()).toList(),
          'claims': claims.map((item) => item.toMap()).toList(),
          'documents': documents.map((item) => item.toMap()).toList(),
          'alerts': alerts.map((item) => item.toMap()).toList(),
        },
      );
    } on DioException catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  String _friendlyError(DioException error) {
    if (error.type == DioExceptionType.connectionError || error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach the insurance backend. Check INSURANCE_API_BASE_URL and confirm the server is running.';
    }
    final data = error.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    return error.message ?? 'Unknown insurance backend error.';
  }
}

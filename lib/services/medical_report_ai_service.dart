import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/storage/hive_service.dart';

class MedicalReportAiAbnormalItem {
  const MedicalReportAiAbnormalItem({
    required this.name,
    required this.value,
    required this.unit,
    required this.status,
    required this.meaning,
  });

  final String name;
  final String value;
  final String unit;
  final String status;
  final String meaning;

  factory MedicalReportAiAbnormalItem.fromMap(Map<String, dynamic> map) {
    return MedicalReportAiAbnormalItem(
      name: (map['name'] ?? '').toString(),
      value: (map['value'] ?? '').toString(),
      unit: (map['unit'] ?? '').toString(),
      status: (map['status'] ?? '').toString(),
      meaning: (map['meaning'] ?? '').toString(),
    );
  }
}

class MedicalReportAiResult {
  const MedicalReportAiResult({
    required this.reportType,
    required this.summary,
    required this.findings,
    required this.abnormalItems,
    required this.comparisonSummary,
    required this.trendHighlights,
    required this.recommendations,
    required this.doctorQuestions,
    required this.safetyNote,
  });

  final String reportType;
  final String summary;
  final List<String> findings;
  final List<MedicalReportAiAbnormalItem> abnormalItems;
  final String comparisonSummary;
  final List<String> trendHighlights;
  final List<String> recommendations;
  final List<String> doctorQuestions;
  final String safetyNote;

  factory MedicalReportAiResult.fromMap(Map<String, dynamic> map) {
    return MedicalReportAiResult(
      reportType: (map['report_type'] ?? 'unknown').toString(),
      summary: (map['summary'] ?? '').toString(),
      findings: ((map['findings'] as List?) ?? const <dynamic>[]).map((e) => e.toString()).toList(),
      abnormalItems: ((map['abnormal_items'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => MedicalReportAiAbnormalItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      comparisonSummary: (map['comparison_summary'] ?? '').toString(),
      trendHighlights: ((map['trend_highlights'] as List?) ?? const <dynamic>[]).map((e) => e.toString()).toList(),
      recommendations: ((map['recommendations'] as List?) ?? const <dynamic>[]).map((e) => e.toString()).toList(),
      doctorQuestions: ((map['doctor_questions'] as List?) ?? const <dynamic>[]).map((e) => e.toString()).toList(),
      safetyNote: (map['safety_note'] ?? '').toString(),
    );
  }
}

class MedicalReportAiHistoryItem {
  const MedicalReportAiHistoryItem({
    required this.fileName,
    required this.createdAt,
    required this.result,
  });

  final String fileName;
  final DateTime createdAt;
  final MedicalReportAiResult result;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'fileName': fileName,
      'createdAt': createdAt.toIso8601String(),
      'result': <String, dynamic>{
        'report_type': result.reportType,
        'summary': result.summary,
        'findings': result.findings,
        'abnormal_items': result.abnormalItems
            .map(
              (item) => <String, dynamic>{
                'name': item.name,
                'value': item.value,
                'unit': item.unit,
                'status': item.status,
                'meaning': item.meaning,
              },
            )
            .toList(),
        'comparison_summary': result.comparisonSummary,
        'trend_highlights': result.trendHighlights,
        'recommendations': result.recommendations,
        'doctor_questions': result.doctorQuestions,
        'safety_note': result.safetyNote,
      },
    };
  }

  factory MedicalReportAiHistoryItem.fromMap(Map<dynamic, dynamic> map) {
    return MedicalReportAiHistoryItem(
      fileName: (map['fileName'] ?? '').toString(),
      createdAt: DateTime.tryParse((map['createdAt'] ?? '').toString()) ?? DateTime.now(),
      result: MedicalReportAiResult.fromMap(Map<String, dynamic>.from((map['result'] as Map?) ?? const <String, dynamic>{})),
    );
  }
}

class MedicalReportAiService {
  static const String _historyKey = 'medical_report_ai_history';

  MedicalReportAiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: const String.fromEnvironment('MEDICAL_REPORT_AI_BASE_URL'),
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(seconds: 50),
                headers: {
                  if (const String.fromEnvironment('MEDICAL_REPORT_AI_BEARER').isNotEmpty)
                    'Authorization': 'Bearer ${const String.fromEnvironment('MEDICAL_REPORT_AI_BEARER')}',
                  'Content-Type': 'application/json',
                },
              ),
            );

  final Dio _dio;

  bool get isConfigured => _dio.options.baseUrl.trim().isNotEmpty;

  Future<void> checkHealth() async {
    if (!isConfigured) {
      throw Exception(
        'AI backend is not configured. Set MEDICAL_REPORT_AI_BASE_URL to your backend endpoint before using AI analysis.',
      );
    }
    try {
      await _dio.get('/health');
    } on DioException catch (e) {
      throw Exception(_friendlyDioError(e));
    }
  }

  Future<List<MedicalReportAiHistoryItem>> loadHistory() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    final raw = box.get(_historyKey, defaultValue: <dynamic>[]);
    return (raw as List)
        .whereType<Map>()
        .map((item) => MedicalReportAiHistoryItem.fromMap(Map<dynamic, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _saveHistoryItem(MedicalReportAiHistoryItem item) async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    final items = await loadHistory();
    final next = <MedicalReportAiHistoryItem>[item, ...items].take(20).toList();
    await box.put(_historyKey, next.map((entry) => entry.toMap()).toList());
  }

  Future<MedicalReportAiResult> analyzeReport({
    required String fileName,
    required String extractedText,
    String? imageBase64,
    String? mimeType,
  }) async {
    if (!isConfigured) {
      throw Exception(
        'AI backend is not configured. Set MEDICAL_REPORT_AI_BASE_URL to your backend endpoint before using AI analysis.',
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/medical-report-analysis',
        data: <String, dynamic>{
          'file_name': fileName,
          'report_text': extractedText,
          if (imageBase64 != null && imageBase64.trim().isNotEmpty) 'image_base64': imageBase64,
          if (mimeType != null && mimeType.trim().isNotEmpty) 'mime_type': mimeType,
          'previous_reports': (await loadHistory())
              .take(5)
              .map(
                (item) => <String, dynamic>{
                  'file_name': item.fileName,
                  'created_at': item.createdAt.toIso8601String(),
                  'report_type': item.result.reportType,
                  'summary': item.result.summary,
                  'abnormal_items': item.result.abnormalItems
                      .map(
                        (abnormal) => <String, dynamic>{
                          'name': abnormal.name,
                          'value': abnormal.value,
                          'unit': abnormal.unit,
                          'status': abnormal.status,
                          'meaning': abnormal.meaning,
                        },
                      )
                      .toList(),
                },
              )
              .toList(),
          'response_schema': <String, dynamic>{
          'type': 'object',
          'required': <String>[
            'report_type',
            'summary',
            'findings',
            'abnormal_items',
            'comparison_summary',
            'trend_highlights',
            'recommendations',
            'doctor_questions',
            'safety_note',
          ],
          'properties': <String, dynamic>{
            'report_type': <String, dynamic>{'type': 'string'},
            'summary': <String, dynamic>{'type': 'string'},
            'findings': <String, dynamic>{'type': 'array', 'items': <String, dynamic>{'type': 'string'}},
            'abnormal_items': <String, dynamic>{
              'type': 'array',
              'items': <String, dynamic>{
                'type': 'object',
                'required': <String>['name', 'value', 'unit', 'status', 'meaning'],
                'properties': <String, dynamic>{
                  'name': <String, dynamic>{'type': 'string'},
                  'value': <String, dynamic>{'type': 'string'},
                  'unit': <String, dynamic>{'type': 'string'},
                  'status': <String, dynamic>{'type': 'string'},
                  'meaning': <String, dynamic>{'type': 'string'},
                },
              },
            },
            'comparison_summary': <String, dynamic>{'type': 'string'},
            'trend_highlights': <String, dynamic>{'type': 'array', 'items': <String, dynamic>{'type': 'string'}},
            'recommendations': <String, dynamic>{'type': 'array', 'items': <String, dynamic>{'type': 'string'}},
            'doctor_questions': <String, dynamic>{'type': 'array', 'items': <String, dynamic>{'type': 'string'}},
            'safety_note': <String, dynamic>{'type': 'string'},
          },
          },
          'system_prompt':
              'You are a medical report explanation assistant. Explain the uploaded medical report in plain language. '
              'Identify the report type, key findings, possible abnormal items, useful follow-up recommendations, trend highlights, and questions the patient can ask a doctor. '
              'If previous reports are provided, compare the current report against older reports and summarize meaningful changes. '
              'Do not claim to diagnose. Do not invent values. If something is unclear, say that it is unclear.',
        },
      );

      final payload = response.data ?? const <String, dynamic>{};
      final data = payload['data'];
      if (data is Map<String, dynamic>) {
        final result = MedicalReportAiResult.fromMap(data);
        await _saveHistoryItem(
          MedicalReportAiHistoryItem(
            fileName: fileName,
            createdAt: DateTime.now(),
            result: result,
          ),
        );
        return result;
      }
      if (data is String && data.trim().isNotEmpty) {
        final result = MedicalReportAiResult.fromMap(Map<String, dynamic>.from(jsonDecode(data) as Map));
        await _saveHistoryItem(
          MedicalReportAiHistoryItem(
            fileName: fileName,
            createdAt: DateTime.now(),
            result: result,
          ),
        );
        return result;
      }
      final result = MedicalReportAiResult.fromMap(payload);
      await _saveHistoryItem(
        MedicalReportAiHistoryItem(
          fileName: fileName,
          createdAt: DateTime.now(),
          result: result,
        ),
      );
      return result;
    } on DioException catch (e) {
      throw Exception(_friendlyDioError(e));
    }
  }

  String _friendlyDioError(DioException error) {
    if (error.type == DioExceptionType.connectionError || error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach the AI backend. Make sure the backend server is running and MEDICAL_REPORT_AI_BASE_URL is correct.';
    }
    if (error.response?.data is Map && (error.response!.data as Map)['error'] != null) {
      return ((error.response!.data as Map)['error']).toString();
    }
    return error.message ?? 'Unknown backend communication error.';
  }
}

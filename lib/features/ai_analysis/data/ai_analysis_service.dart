import 'dart:convert';

import 'package:dio/dio.dart';

class AiRiskItem {
  const AiRiskItem({
    required this.name,
    required this.level,
    required this.reason,
  });

  final String name;
  final String level;
  final String reason;

  factory AiRiskItem.fromMap(Map<String, dynamic> map) {
    return AiRiskItem(
      name: (map['name'] ?? '').toString(),
      level: (map['level'] ?? '').toString(),
      reason: (map['reason'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'level': level,
        'reason': reason,
      };
}

class AiWeeklyPlan {
  const AiWeeklyPlan({
    this.diet = const <String>[],
    this.exercise = const <String>[],
    this.sleep = const <String>[],
  });

  final List<String> diet;
  final List<String> exercise;
  final List<String> sleep;

  factory AiWeeklyPlan.fromMap(Map<String, dynamic> map) {
    return AiWeeklyPlan(
      diet: ((map['diet'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
      exercise: ((map['exercise'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
      sleep: ((map['sleep'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'diet': diet,
        'exercise': exercise,
        'sleep': sleep,
      };
}

class AiAnalysisResult {
  const AiAnalysisResult({
    required this.healthScore,
    required this.summary,
    required this.currentStatus,
    required this.riskPrediction,
    required this.lifestyleSuggestions,
    required this.doctorSuggestions,
    required this.trendInsights,
    required this.weeklyPlan,
    required this.disclaimer,
  });

  final int healthScore;
  final String summary;
  final List<String> currentStatus;
  final List<AiRiskItem> riskPrediction;
  final List<String> lifestyleSuggestions;
  final List<String> doctorSuggestions;
  final List<String> trendInsights;
  final AiWeeklyPlan weeklyPlan;
  final String disclaimer;

  factory AiAnalysisResult.fromMap(Map<String, dynamic> map) {
    return AiAnalysisResult(
      healthScore: map['health_score'] is num ? (map['health_score'] as num).round() : 0,
      summary: (map['summary'] ?? '').toString(),
      currentStatus: ((map['current_health_status'] as List?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      riskPrediction: ((map['risk_prediction'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((item) => AiRiskItem.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      lifestyleSuggestions: ((map['lifestyle_suggestions'] as List?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      doctorSuggestions: ((map['doctor_suggestions'] as List?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      trendInsights: ((map['trend_insights'] as List?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      weeklyPlan: AiWeeklyPlan.fromMap(
        Map<String, dynamic>.from((map['weekly_plan'] as Map?) ?? const <String, dynamic>{}),
      ),
      disclaimer: (map['disclaimer'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'health_score': healthScore,
        'summary': summary,
        'current_health_status': currentStatus,
        'risk_prediction': riskPrediction.map((item) => item.toMap()).toList(),
        'lifestyle_suggestions': lifestyleSuggestions,
        'doctor_suggestions': doctorSuggestions,
        'trend_insights': trendInsights,
        'weekly_plan': weeklyPlan.toMap(),
        'disclaimer': disclaimer,
      };
}

class AiChatReply {
  const AiChatReply({
    required this.answer,
    this.relatedPoints = const <String>[],
    required this.disclaimer,
  });

  final String answer;
  final List<String> relatedPoints;
  final String disclaimer;

  factory AiChatReply.fromMap(Map<String, dynamic> map) {
    return AiChatReply(
      answer: (map['answer'] ?? '').toString(),
      relatedPoints: ((map['related_points'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
      disclaimer: (map['disclaimer'] ?? '').toString(),
    );
  }
}

class AiAnalysisService {
  AiAnalysisService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: const String.fromEnvironment('MEDICAL_REPORT_AI_BASE_URL'),
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(seconds: 60),
                headers: {
                  if (const String.fromEnvironment('MEDICAL_REPORT_AI_BEARER').isNotEmpty)
                    'Authorization': 'Bearer ${const String.fromEnvironment('MEDICAL_REPORT_AI_BEARER')}',
                  'Content-Type': 'application/json',
                },
              ),
            );

  final Dio _dio;

  bool get isConfigured => _dio.options.baseUrl.trim().isNotEmpty;

  Future<AiAnalysisResult> analyzeHealth({
    required Map<String, dynamic> input,
    required AiAnalysisResult ruleBasedResult,
  }) async {
    if (!isConfigured) return ruleBasedResult;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/health-analysis',
        data: {
          'input': input,
          'rule_based_result': ruleBasedResult.toMap(),
        },
      );
      final payload = response.data ?? const <String, dynamic>{};
      final data = payload['data'];
      if (data is Map<String, dynamic>) {
        return AiAnalysisResult.fromMap(data);
      }
      if (data is String && data.trim().isNotEmpty) {
        return AiAnalysisResult.fromMap(Map<String, dynamic>.from(jsonDecode(data) as Map));
      }
      return ruleBasedResult;
    } on DioException catch (_) {
      return ruleBasedResult;
    }
  }

  Future<AiChatReply> askHealthQuestion({
    required Map<String, dynamic> input,
    required String question,
    required AiAnalysisResult contextResult,
  }) async {
    if (!isConfigured) {
      return AiChatReply(
        answer:
            'Based on your current profile and tracked data, focus on the main lifestyle suggestions above and consult a healthcare professional for deeper interpretation.',
        relatedPoints: contextResult.currentStatus.take(2).toList(),
        disclaimer: contextResult.disclaimer,
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/health-analysis/chat',
        data: {
          'input': input,
          'question': question,
          'analysis_context': contextResult.toMap(),
        },
      );
      final payload = response.data ?? const <String, dynamic>{};
      final data = payload['data'];
      if (data is Map<String, dynamic>) {
        return AiChatReply.fromMap(data);
      }
      if (data is String && data.trim().isNotEmpty) {
        return AiChatReply.fromMap(Map<String, dynamic>.from(jsonDecode(data) as Map));
      }
    } on DioException catch (_) {
      // Fall through to local fallback below.
    }
    return AiChatReply(
      answer:
          'I could not reach the AI backend, so please use the current analysis cards and follow up with a healthcare professional for medical interpretation.',
      relatedPoints: contextResult.lifestyleSuggestions.take(2).toList(),
      disclaimer: contextResult.disclaimer,
    );
  }
}

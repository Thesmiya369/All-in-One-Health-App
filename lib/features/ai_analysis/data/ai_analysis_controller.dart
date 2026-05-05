import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/health_documents_service.dart';
import '../../dashboard/data/health_repository.dart';
import '../../dashboard/data/home_controller.dart';
import '../../lifestyle/data/lifestyle_controller.dart';
import '../../profile/data/profile_controller.dart';
import 'ai_analysis_service.dart';

class AiChatMessage {
  const AiChatMessage({
    required this.question,
    required this.answer,
    required this.createdAt,
  });

  final String question;
  final String answer;
  final DateTime createdAt;
}

class AiAnalysisState {
  const AiAnalysisState({
    this.isAnalyzing = false,
    this.isChatLoading = false,
    this.result,
    this.chatMessages = const <AiChatMessage>[],
    this.error,
    this.backendUsed = false,
    this.lastInput = const <String, dynamic>{},
  });

  final bool isAnalyzing;
  final bool isChatLoading;
  final AiAnalysisResult? result;
  final List<AiChatMessage> chatMessages;
  final String? error;
  final bool backendUsed;
  final Map<String, dynamic> lastInput;

  AiAnalysisState copyWith({
    bool? isAnalyzing,
    bool? isChatLoading,
    AiAnalysisResult? result,
    List<AiChatMessage>? chatMessages,
    String? error,
    bool clearError = false,
    bool? backendUsed,
    Map<String, dynamic>? lastInput,
  }) {
    return AiAnalysisState(
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isChatLoading: isChatLoading ?? this.isChatLoading,
      result: result ?? this.result,
      chatMessages: chatMessages ?? this.chatMessages,
      error: clearError ? null : (error ?? this.error),
      backendUsed: backendUsed ?? this.backendUsed,
      lastInput: lastInput ?? this.lastInput,
    );
  }
}

class AiAnalysisController extends StateNotifier<AiAnalysisState> {
  AiAnalysisController(this._ref, this._service) : super(const AiAnalysisState());

  final Ref _ref;
  final AiAnalysisService _service;

  Future<void> runAnalysis() async {
    state = state.copyWith(isAnalyzing: true, clearError: true);
    try {
      final input = _buildStructuredInput();
      final ruleBased = _buildRuleBasedResult(input);
      final result = await _service.analyzeHealth(
        input: input,
        ruleBasedResult: ruleBased,
      );
      state = state.copyWith(
        isAnalyzing: false,
        result: result,
        backendUsed: _service.isConfigured,
        lastInput: input,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isAnalyzing: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> askQuestion(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;
    final result = state.result;
    if (result == null) {
      await runAnalysis();
    }
    final freshResult = state.result;
    if (freshResult == null) return;

    state = state.copyWith(isChatLoading: true, clearError: true);
    try {
      final reply = await _service.askHealthQuestion(
        input: state.lastInput.isEmpty ? _buildStructuredInput() : state.lastInput,
        question: trimmed,
        contextResult: freshResult,
      );
      state = state.copyWith(
        isChatLoading: false,
        chatMessages: [
          ...state.chatMessages,
          AiChatMessage(
            question: trimmed,
            answer: '${reply.answer}\n\n${reply.disclaimer}',
            createdAt: DateTime.now(),
          ),
        ],
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isChatLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Map<String, dynamic> _buildStructuredInput() {
    final profile = _ref.read(profileProvider).profile;
    final homeController = _ref.read(homeProvider.notifier);
    final lifestyle = _ref.read(lifestyleProvider);
    final lifestyleController = _ref.read(lifestyleProvider.notifier);
    final recordsState = _ref.read(healthDocumentsProvider);
    final recordsController = _ref.read(healthDocumentsProvider.notifier);
    final metrics = _ref.read(healthMetricsStreamProvider).valueOrNull;

    final bmi = _bmi(profile.heightCm, profile.weightKg);
    final latestSnapshot = homeController.snapshotForDate(DateTime.now());
    final latestLabs = <Map<String, dynamic>>[];
    for (final record in recordsState.records.where((item) => item.numericValue != null).take(12)) {
      latestLabs.add({
        'title': record.title,
        'test_type': record.testType,
        'value': record.numericValue,
        'unit': record.numericUnit,
        'recorded_at': record.recordedAt.toIso8601String(),
        'notes': record.notes,
      });
    }

    return {
      'profile': {
        'age': profile.age,
        'gender': profile.gender,
        'height_cm': profile.heightCm,
        'weight_kg': profile.weightKg,
        'bmi': bmi,
        'blood_group': profile.bloodGroup,
        'lifestyle': {
          'sleep_minutes': latestSnapshot?.sleepMinutes ?? 0,
          'water_ml': latestSnapshot?.waterMl ?? 0,
          'activity_level': _activityLevel(metrics?.steps ?? latestSnapshot?.steps ?? 0),
          'diet': {
            'today_calories': lifestyle.foodLogs.fold<int>(0, (sum, item) => sum + item.calories),
            'logged_meals': lifestyle.foodLogs.take(6).map((item) => item.name).toList(),
          },
        },
        'medical_history': {
          'conditions': profile.existingConditions,
          'other_condition': profile.otherCondition,
          'medications': profile.medications,
          'allergies': profile.allergies,
        },
        'family_history': profile.familyHistory.map((item) => item.toMap()).toList(),
        'symptoms': <String>[],
        'health_goals': profile.healthGoals.map((goal) => goal.toMap()).toList(),
      },
      'health_records': {
        'lab_reports': latestLabs,
        'prescriptions': recordsState.records
            .where((item) => item.category == HealthRecordCategory.prescriptions)
            .take(6)
            .map((item) => {
                  'title': item.title,
                  'doctor': item.doctor,
                  'notes': item.notes,
                })
            .toList(),
        'medical_documents': recordsState.records.take(8).map((item) => item.toMap()).toList(),
        'record_insights': recordsController.buildAnalysis().insights,
      },
      'activity_data': {
        'sleep_patterns': homeController.seriesFor(HomeMetricType.sleep, HomeMetricRange.weekly, DateTime.now()),
        'water_intake': homeController.seriesFor(HomeMetricType.water, HomeMetricRange.weekly, DateTime.now()),
        'exercise_habits': {
          'completed_ratio_today': lifestyleController.exerciseCompletionRatioToday(),
          'weekly_exercise_progress': lifestyleController.weeklyExerciseProgress(),
        },
        'daily_activity': {
          'steps': metrics?.steps ?? latestSnapshot?.steps ?? 0,
          'heart_rate': metrics?.heartRate ?? latestSnapshot?.heartRate ?? 0,
          'calories': metrics?.calories ?? latestSnapshot?.calories ?? 0,
        },
      },
    };
  }

  AiAnalysisResult _buildRuleBasedResult(Map<String, dynamic> input) {
    final profile = input['profile'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final lifestyle = profile['lifestyle'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final medical = profile['medical_history'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final family = (profile['family_history'] as List?) ?? const <dynamic>[];
    final labs = ((input['health_records'] as Map<String, dynamic>?)?['lab_reports'] as List?) ?? const <dynamic>[];
    final activity = ((input['activity_data'] as Map<String, dynamic>?)?['daily_activity'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};

    final bmi = (profile['bmi'] as num?)?.toDouble();
    final sleepMinutes = (lifestyle['sleep_minutes'] as num?)?.toInt() ?? 0;
    final waterMl = (lifestyle['water_ml'] as num?)?.toInt() ?? 0;
    final steps = (activity['steps'] as num?)?.toInt() ?? 0;
    final conditions = ((medical['conditions'] as List?) ?? const <dynamic>[]).map((item) => item.toString().toLowerCase()).toList();
    final familyConditions = family
        .whereType<Map>()
        .map((item) => (item['condition'] ?? '').toString().toLowerCase())
        .toList();

    final currentStatus = <String>[];
    final lifestyleSuggestions = <String>[];
    final trendInsights = <String>[];
    final doctorSuggestions = <String>{'General physician'}.toList();
    final risks = <AiRiskItem>[];

    if (bmi != null) {
      if (bmi >= 25) {
        currentStatus.add('Your BMI is in the overweight range.');
        lifestyleSuggestions.add('Aim for steady activity and balanced meals to support weight management.');
        doctorSuggestions.add('Dietician');
      } else if (bmi < 18.5) {
        currentStatus.add('Your BMI is in the underweight range.');
        lifestyleSuggestions.add('Review calorie intake and balanced nutrition to support healthy weight gain.');
        doctorSuggestions.add('Dietician');
      } else {
        currentStatus.add('Your BMI is currently in the recommended range.');
      }
    }

    if (sleepMinutes > 0 && sleepMinutes < 420) {
      currentStatus.add('Your sleep is below recommended levels.');
      lifestyleSuggestions.add('Try a more consistent bedtime and reduce late-night screen time.');
    }
    if (waterMl > 0 && waterMl < 1800) {
      currentStatus.add('Your water intake appears lower than your target.');
      lifestyleSuggestions.add('Spread water intake across the day and keep a bottle nearby.');
    }
    if (steps < 5000) {
      currentStatus.add('Your daily activity level is currently on the lower side.');
      lifestyleSuggestions.add('Add short walking sessions to improve daily movement.');
    }

    final glucose = _latestLabValue(labs, 'glucose');
    final cholesterol = _latestLabValue(labs, 'cholesterol');

    final diabetesRiskScore = (familyConditions.any((item) => item.contains('diabetes')) ? 2 : 0) +
        (glucose != null && glucose >= 110 ? 2 : 0) +
        (steps < 5000 ? 1 : 0) +
        ((bmi ?? 0) >= 25 ? 1 : 0);
    risks.add(
      AiRiskItem(
        name: 'Diabetes',
        level: _riskLevel(diabetesRiskScore),
        reason: diabetesRiskScore >= 3
            ? 'Family history, activity pattern, or glucose-related values suggest a higher general risk.'
            : 'Current profile and lifestyle suggest a lower general risk right now.',
      ),
    );

    final heartRiskScore = (familyConditions.any((item) => item.contains('heart')) ? 2 : 0) +
        (cholesterol != null && cholesterol >= 200 ? 2 : 0) +
        (steps < 5000 ? 1 : 0) +
        ((bmi ?? 0) >= 25 ? 1 : 0);
    if (heartRiskScore >= 3) {
      doctorSuggestions.add('Cardiologist');
    }
    risks.add(
      AiRiskItem(
        name: 'Heart disease',
        level: _riskLevel(heartRiskScore),
        reason: heartRiskScore >= 3
            ? 'Activity level, family history, or cholesterol-related data suggest higher cardiovascular risk.'
            : 'Current profile suggests a lower general cardiovascular risk right now.',
      ),
    );

    final homeController = _ref.read(homeProvider.notifier);
    final sleepSeries = homeController.seriesFor(HomeMetricType.sleep, HomeMetricRange.weekly, DateTime.now());
    if (sleepSeries.length >= 2) {
      final first = sleepSeries.first;
      final last = sleepSeries.last;
      if (last > first) {
        trendInsights.add('Your sleep duration has improved recently.');
      } else if (last < first) {
        trendInsights.add('Your sleep duration has declined recently.');
      }
    }
    final waterSeries = homeController.seriesFor(HomeMetricType.water, HomeMetricRange.weekly, DateTime.now());
    if (waterSeries.length >= 2 && waterSeries.last > waterSeries.first) {
      trendInsights.add('Your hydration trend is improving compared with earlier this week.');
    }
    if (glucose != null && glucose >= 110) {
      trendInsights.add('Recent glucose-related values are above an ideal wellness target and worth monitoring.');
    }

    final score = _healthScore(
      sleepMinutes: sleepMinutes,
      steps: steps,
      waterMl: waterMl,
      labs: labs,
      dietCalories: ((lifestyle['diet'] as Map<String, dynamic>?)?['today_calories'] as num?)?.toInt() ?? 0,
    );

    final weeklyPlan = AiWeeklyPlan(
      diet: <String>[
        'Build meals around fiber, hydration, and regular meal timing.',
        'Choose one meal this week to make lighter and more balanced.',
      ],
      exercise: <String>[
        'Schedule 4 short walks or low-impact sessions this week.',
        'Add 2 simple strength or mobility sessions at home.',
      ],
      sleep: <String>[
        'Keep a consistent bedtime for at least 5 nights this week.',
        'Create a 30-minute wind-down routine before sleep.',
      ],
    );

    return AiAnalysisResult(
      healthScore: score,
      summary: 'Hybrid analysis generated from your profile, records, activity, and rule-based health patterns.',
      currentStatus: currentStatus.isEmpty ? <String>['Not enough data yet. Add more profile or tracking data for stronger insights.'] : currentStatus,
      riskPrediction: risks,
      lifestyleSuggestions: lifestyleSuggestions.isEmpty
          ? <String>['Keep building steady sleep, hydration, and activity habits through the week.']
          : lifestyleSuggestions,
      doctorSuggestions: doctorSuggestions.toSet().toList(),
      trendInsights: trendInsights.isEmpty ? <String>['Add more tracked days and records to unlock deeper trend insights.'] : trendInsights,
      weeklyPlan: weeklyPlan,
      disclaimer: 'This is not medical advice. Please consult a healthcare professional.',
    );
  }

  double? _bmi(double? heightCm, double? weightKg) {
    if (heightCm == null || weightKg == null || heightCm <= 0) return null;
    final heightMeters = heightCm / 100;
    return weightKg / (heightMeters * heightMeters);
  }

  String _activityLevel(int steps) {
    if (steps >= 9000) return 'high';
    if (steps >= 5000) return 'moderate';
    return 'low';
  }

  String _riskLevel(int score) {
    if (score >= 4) return 'High';
    if (score >= 2) return 'Medium';
    return 'Low';
  }

  int _healthScore({
    required int sleepMinutes,
    required int steps,
    required int waterMl,
    required List<dynamic> labs,
    required int dietCalories,
  }) {
    var score = 100;
    if (sleepMinutes > 0 && sleepMinutes < 420) score -= 18;
    if (steps < 5000) score -= 18;
    if (waterMl > 0 && waterMl < 1800) score -= 10;
    if (dietCalories == 0) score -= 8;
    final glucose = _latestLabValue(labs, 'glucose');
    final cholesterol = _latestLabValue(labs, 'cholesterol');
    if (glucose != null && glucose >= 110) score -= 12;
    if (cholesterol != null && cholesterol >= 200) score -= 12;
    return score.clamp(30, 100);
  }

  double? _latestLabValue(List<dynamic> labs, String keyword) {
    for (final item in labs) {
      if (item is Map) {
        final title = ((item['title'] ?? '').toString() + ' ' + (item['test_type'] ?? '').toString()).toLowerCase();
        if (title.contains(keyword) && item['value'] is num) {
          return (item['value'] as num).toDouble();
        }
      }
    }
    return null;
  }
}

final aiAnalysisServiceProvider = Provider<AiAnalysisService>((ref) => AiAnalysisService());

final aiAnalysisProvider = StateNotifierProvider<AiAnalysisController, AiAnalysisState>(
  (ref) => AiAnalysisController(ref, ref.watch(aiAnalysisServiceProvider)),
);

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/storage/hive_service.dart';
import '../../../features/dashboard/data/health_repository.dart';
import '../../../features/profile/data/profile_controller.dart';
import '../../../services/health_documents_service.dart';
import '../../../services/notifications_service.dart';

class HabitEntry {
  const HabitEntry({
    required this.id,
    required this.name,
    this.reminderHour,
    this.reminderMinute,
    this.completedDates = const <String>[],
  });

  final String id;
  final String name;
  final int? reminderHour;
  final int? reminderMinute;
  final List<String> completedDates;

  bool isCompletedOn(String dayKey) => completedDates.contains(dayKey);

  int currentStreak() {
    final sorted = [...completedDates]..sort();
    var streak = 0;
    var cursor = DateUtils.dateOnly(DateTime.now());
    while (sorted.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'completedDates': completedDates,
      };

  factory HabitEntry.fromMap(Map<dynamic, dynamic> map) {
    return HabitEntry(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      reminderHour: map['reminderHour'] is num ? (map['reminderHour'] as num).toInt() : null,
      reminderMinute: map['reminderMinute'] is num ? (map['reminderMinute'] as num).toInt() : null,
      completedDates:
          ((map['completedDates'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
    );
  }
}

class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.name,
    required this.mealType,
    required this.calories,
    required this.loggedAt,
    this.portionAmount = 1,
    this.portionUnit = 'serving',
  });

  final String id;
  final String name;
  final String mealType;
  final int calories;
  final DateTime loggedAt;
  final double portionAmount;
  final String portionUnit;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'mealType': mealType,
        'calories': calories,
        'loggedAt': loggedAt.toIso8601String(),
        'portionAmount': portionAmount,
        'portionUnit': portionUnit,
      };

  factory FoodLogEntry.fromMap(Map<dynamic, dynamic> map) {
    return FoodLogEntry(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      mealType: (map['mealType'] ?? '').toString(),
      calories: map['calories'] is num ? (map['calories'] as num).toInt() : 0,
      loggedAt: DateTime.tryParse((map['loggedAt'] ?? '').toString()) ?? DateTime.now(),
      portionAmount: map['portionAmount'] is num ? (map['portionAmount'] as num).toDouble() : 1,
      portionUnit: (map['portionUnit'] ?? 'serving').toString(),
    );
  }
}

class DietMeal {
  const DietMeal({
    required this.mealType,
    required this.title,
    required this.description,
    required this.calories,
  });

  final String mealType;
  final String title;
  final String description;
  final int calories;
}

class ExerciseEntry {
  const ExerciseEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.focusArea,
    this.beginnerFriendly = true,
    this.completedDates = const <String>[],
  });

  final String id;
  final String title;
  final String description;
  final int durationMinutes;
  final String focusArea;
  final bool beginnerFriendly;
  final List<String> completedDates;

  bool isCompletedOn(String dayKey) => completedDates.contains(dayKey);

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'durationMinutes': durationMinutes,
        'focusArea': focusArea,
        'beginnerFriendly': beginnerFriendly,
        'completedDates': completedDates,
      };

  factory ExerciseEntry.fromMap(Map<dynamic, dynamic> map) {
    return ExerciseEntry(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      durationMinutes: map['durationMinutes'] is num ? (map['durationMinutes'] as num).toInt() : 15,
      focusArea: (map['focusArea'] ?? '').toString(),
      beginnerFriendly: map['beginnerFriendly'] != false,
      completedDates:
          ((map['completedDates'] as List?) ?? const <dynamic>[]).map((item) => item.toString()).toList(),
    );
  }
}

class PeriodLogEntry {
  const PeriodLogEntry({
    required this.id,
    required this.date,
    required this.flow,
    required this.mood,
    required this.cramps,
    this.notes = '',
  });

  final String id;
  final DateTime date;
  final String flow;
  final String mood;
  final String cramps;
  final String notes;

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date.toIso8601String(),
        'flow': flow,
        'mood': mood,
        'cramps': cramps,
        'notes': notes,
      };

  factory PeriodLogEntry.fromMap(Map<dynamic, dynamic> map) {
    return PeriodLogEntry(
      id: (map['id'] ?? '').toString(),
      date: DateTime.tryParse((map['date'] ?? '').toString()) ?? DateTime.now(),
      flow: (map['flow'] ?? 'Medium').toString(),
      mood: (map['mood'] ?? 'Okay').toString(),
      cramps: (map['cramps'] ?? 'None').toString(),
      notes: (map['notes'] ?? '').toString(),
    );
  }
}

class PeriodCycleSummary {
  const PeriodCycleSummary({
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.flow,
    required this.mood,
    required this.cramps,
    required this.notes,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final String flow;
  final String mood;
  final String cramps;
  final String notes;
}

class LifestyleState {
  const LifestyleState({
    this.isLoading = true,
    this.habits = const <HabitEntry>[],
    this.foodLogs = const <FoodLogEntry>[],
    this.exercises = const <ExerciseEntry>[],
    this.periodLogs = const <PeriodLogEntry>[],
    this.fitnessLevel = 'Beginner',
    this.error,
    this.assistantResponse = '',
  });

  final bool isLoading;
  final List<HabitEntry> habits;
  final List<FoodLogEntry> foodLogs;
  final List<ExerciseEntry> exercises;
  final List<PeriodLogEntry> periodLogs;
  final String fitnessLevel;
  final String? error;
  final String assistantResponse;

  LifestyleState copyWith({
    bool? isLoading,
    List<HabitEntry>? habits,
    List<FoodLogEntry>? foodLogs,
    List<ExerciseEntry>? exercises,
    List<PeriodLogEntry>? periodLogs,
    String? fitnessLevel,
    String? error,
    bool clearError = false,
    String? assistantResponse,
  }) {
    return LifestyleState(
      isLoading: isLoading ?? this.isLoading,
      habits: habits ?? this.habits,
      foodLogs: foodLogs ?? this.foodLogs,
      exercises: exercises ?? this.exercises,
      periodLogs: periodLogs ?? this.periodLogs,
      fitnessLevel: fitnessLevel ?? this.fitnessLevel,
      error: clearError ? null : (error ?? this.error),
      assistantResponse: assistantResponse ?? this.assistantResponse,
    );
  }
}

class LifestyleController extends StateNotifier<LifestyleState> {
  LifestyleController(this._ref, this._notifications) : super(const LifestyleState()) {
    _load();
  }

  static const String _habitsKey = 'lifestyle_habits';
  static const String _foodLogsKey = 'lifestyle_food_logs';
  static const String _exercisesKey = 'lifestyle_exercises';
  static const String _periodLogsKey = 'lifestyle_period_logs';
  static const String _fitnessLevelKey = 'lifestyle_fitness_level';

  final Ref _ref;
  final NotificationsService _notifications;

  static const Map<String, Map<String, double>> _foodCalories = <String, Map<String, double>>{
    'apple': <String, double>{'piece': 95, '100 g': 52},
    'banana': <String, double>{'piece': 105, '100 g': 89},
    'rice': <String, double>{'100 g': 130, 'cup': 205},
    'chapati': <String, double>{'piece': 120},
    'roti': <String, double>{'piece': 120},
    'egg': <String, double>{'piece': 78},
    'milk': <String, double>{'100 ml': 61, 'cup': 122},
    'curd': <String, double>{'100 g': 98, 'cup': 154},
    'yogurt': <String, double>{'100 g': 98, 'cup': 154},
    'oats': <String, double>{'100 g': 389, 'cup': 307},
    'dal': <String, double>{'100 g': 116, 'cup': 198},
    'chicken breast': <String, double>{'100 g': 165, 'piece': 220},
    'paneer': <String, double>{'100 g': 265},
    'bread': <String, double>{'slice': 80, '100 g': 265},
    'salad': <String, double>{'100 g': 33, 'cup': 40},
    'almonds': <String, double>{'100 g': 579, 'tablespoon': 52},
    'tea': <String, double>{'cup': 30},
    'coffee': <String, double>{'cup': 5},
  };

  String get _todayKey => _dayKey(DateTime.now());

  Future<void> _load() async {
    try {
      final box = await HiveService.openBox(HiveService.healthBoxName);
      final habitsRaw = (box.get(_habitsKey, defaultValue: <dynamic>[]) as List);
      final foodLogsRaw = (box.get(_foodLogsKey, defaultValue: <dynamic>[]) as List);
      final exercisesRaw = (box.get(_exercisesKey, defaultValue: <dynamic>[]) as List);
      final periodLogsRaw = (box.get(_periodLogsKey, defaultValue: <dynamic>[]) as List);
      final fitnessLevel = (box.get(_fitnessLevelKey, defaultValue: 'Beginner') ?? 'Beginner').toString();

      final habits = habitsRaw
          .whereType<Map>()
          .map((item) => HabitEntry.fromMap(Map<dynamic, dynamic>.from(item)))
          .toList();
      final foodLogs = foodLogsRaw
          .whereType<Map>()
          .map((item) => FoodLogEntry.fromMap(Map<dynamic, dynamic>.from(item)))
          .toList();
      final exercises = exercisesRaw
          .whereType<Map>()
          .map((item) => ExerciseEntry.fromMap(Map<dynamic, dynamic>.from(item)))
          .toList();
      final periodLogs = periodLogsRaw
          .whereType<Map>()
          .map((item) => PeriodLogEntry.fromMap(Map<dynamic, dynamic>.from(item)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      state = state.copyWith(
        isLoading: false,
        habits: habits,
        foodLogs: foodLogs,
        exercises: exercises.isEmpty ? _buildExercisePlan(fitnessLevel) : exercises,
        periodLogs: periodLogs,
        fitnessLevel: fitnessLevel,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> addHabit({
    required String name,
    TimeOfDay? reminderTime,
  }) async {
    final entry = HabitEntry(
      id: _id(),
      name: name.trim(),
      reminderHour: reminderTime?.hour,
      reminderMinute: reminderTime?.minute,
    );
    final habits = [...state.habits, entry];
    state = state.copyWith(habits: habits, clearError: true);
    await _save();
    try {
      await _scheduleHabitReminder(entry);
    } catch (_) {
      state = state.copyWith(
        error: 'Habit saved, but reminder scheduling could not be completed on this device.',
      );
    }
  }

  Future<void> toggleHabit(String habitId) async {
    final habits = state.habits.map((habit) {
      if (habit.id != habitId) return habit;
      final dates = [...habit.completedDates];
      if (dates.contains(_todayKey)) {
        dates.remove(_todayKey);
      } else {
        dates.add(_todayKey);
      }
      return HabitEntry(
        id: habit.id,
        name: habit.name,
        reminderHour: habit.reminderHour,
        reminderMinute: habit.reminderMinute,
        completedDates: dates,
      );
    }).toList();
    state = state.copyWith(habits: habits, clearError: true);
    await _save();
  }

  Future<void> addFoodLog({
    required String name,
    required String mealType,
    required double portionAmount,
    required String portionUnit,
  }) async {
    final calories = estimateCalories(name, portionAmount, portionUnit);
    final logs = [
      FoodLogEntry(
        id: _id(),
        name: name.trim(),
        mealType: mealType,
        calories: calories,
        loggedAt: DateTime.now(),
        portionAmount: portionAmount,
        portionUnit: portionUnit,
      ),
      ...state.foodLogs,
    ];
    state = state.copyWith(foodLogs: logs, clearError: true);
    await _save();
  }

  Future<void> toggleExercise(String exerciseId) async {
    final exercises = state.exercises.map((exercise) {
      if (exercise.id != exerciseId) return exercise;
      final dates = [...exercise.completedDates];
      if (dates.contains(_todayKey)) {
        dates.remove(_todayKey);
      } else {
        dates.add(_todayKey);
      }
      return ExerciseEntry(
        id: exercise.id,
        title: exercise.title,
        description: exercise.description,
        durationMinutes: exercise.durationMinutes,
        focusArea: exercise.focusArea,
        beginnerFriendly: exercise.beginnerFriendly,
        completedDates: dates,
      );
    }).toList();
    state = state.copyWith(exercises: exercises, clearError: true);
    await _save();
  }

  Future<void> savePeriodLog({
    required DateTime date,
    required String flow,
    required String mood,
    required String cramps,
    String notes = '',
  }) async {
    final key = _dayKey(date);
    final logs = [...state.periodLogs];
    final index = logs.indexWhere((entry) => _dayKey(entry.date) == key);
    final entry = PeriodLogEntry(
      id: index >= 0 ? logs[index].id : _id(),
      date: DateUtils.dateOnly(date),
      flow: flow,
      mood: mood,
      cramps: cramps,
      notes: notes.trim(),
    );
    if (index >= 0) {
      logs[index] = entry;
    } else {
      logs.add(entry);
    }
    logs.sort((a, b) => b.date.compareTo(a.date));
    state = state.copyWith(periodLogs: logs, clearError: true);
    await _save();
  }

  Future<void> savePeriodRange({
    required DateTime startDate,
    required DateTime endDate,
    required String flow,
    required String mood,
    required String cramps,
    String notes = '',
  }) async {
    final start = DateUtils.dateOnly(startDate);
    final end = DateUtils.dateOnly(endDate);
    if (end.isBefore(start)) return;

    final logs = [...state.periodLogs];
    for (var date = start; !date.isAfter(end); date = date.add(const Duration(days: 1))) {
      final key = _dayKey(date);
      final index = logs.indexWhere((entry) => _dayKey(entry.date) == key);
      final entry = PeriodLogEntry(
        id: index >= 0 ? logs[index].id : _id(),
        date: date,
        flow: flow,
        mood: mood,
        cramps: cramps,
        notes: notes.trim(),
      );
      if (index >= 0) {
        logs[index] = entry;
      } else {
        logs.add(entry);
      }
    }
    logs.sort((a, b) => b.date.compareTo(a.date));
    state = state.copyWith(periodLogs: logs, clearError: true);
    await _save();
  }

  PeriodLogEntry? periodLogFor(DateTime date) {
    final key = _dayKey(date);
    for (final entry in state.periodLogs) {
      if (_dayKey(entry.date) == key) return entry;
    }
    return null;
  }

  Future<void> setFitnessLevel(String level) async {
    final exercises = _buildExercisePlan(level);
    state = state.copyWith(
      fitnessLevel: level,
      exercises: exercises,
      clearError: true,
    );
    await _save();
  }

  void answerAssistantQuery(String query) {
    final profile = _ref.read(profileProvider).profile;
    final tips = <String>[];
    if (profile.healthGoals.isNotEmpty) {
      tips.add('Goals: ${profile.healthGoals.map((goal) => goal.name).join(', ')}.');
    }
    if (profile.existingConditions.isNotEmpty) {
      tips.add('Conditions to consider: ${profile.existingConditions.join(', ')}.');
    }
    if (query.toLowerCase().contains('diet')) {
      tips.add('Favor meal consistency, high-fiber foods, hydration, and portions aligned with your calorie target.');
    } else if (query.toLowerCase().contains('exercise')) {
      tips.add('Aim for steady low-impact movement first and build duration before intensity.');
    } else if (query.toLowerCase().contains('habit')) {
      tips.add('Stack one small habit with an existing routine and protect the streak with a daily reminder.');
    } else {
      tips.add('Focus on one habit, one meal improvement, and one movement session today for sustainable progress.');
    }
    state = state.copyWith(assistantResponse: tips.join(' '));
  }

  Future<void> _save() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_habitsKey, state.habits.map((item) => item.toMap()).toList());
    await box.put(_foodLogsKey, state.foodLogs.map((item) => item.toMap()).toList());
    await box.put(_exercisesKey, state.exercises.map((item) => item.toMap()).toList());
    await box.put(_periodLogsKey, state.periodLogs.map((item) => item.toMap()).toList());
    await box.put(_fitnessLevelKey, state.fitnessLevel);
  }

  Future<void> _scheduleHabitReminder(HabitEntry habit) async {
    if (habit.reminderHour == null || habit.reminderMinute == null) return;
    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, habit.reminderHour!, habit.reminderMinute!);
    if (when.isBefore(now)) {
      when = when.add(const Duration(days: 1));
    }
    await _notifications.scheduleOneTimeReminder(
      id: habit.id.hashCode.abs() % 2147483647,
      title: 'Habit reminder',
      body: 'Remember to complete "${habit.name}" today.',
      dateTime: when,
    );
  }

  List<DietMeal> buildDietPlan() {
    final profile = _ref.read(profileProvider).profile;
    final conditions = profile.existingConditions.map((item) => item.toLowerCase()).toSet();
    final targetCalories = targetCaloriesForProfile();
    final breakfastTitle = conditions.contains('diabetes') ? 'Oats and boiled eggs' : 'Fruit yogurt bowl';
    final lunchTitle = conditions.contains('heart disease') ? 'Grilled vegetables with dal' : 'Balanced rice bowl';
    final dinnerTitle = conditions.contains('thyroid') ? 'Light protein dinner' : 'Chapati with mixed vegetables';

    return [
      DietMeal(
        mealType: 'Breakfast',
        title: breakfastTitle,
        description: 'High-fiber start with hydration and moderate protein.',
        calories: (targetCalories * 0.25).round(),
      ),
      DietMeal(
        mealType: 'Lunch',
        title: lunchTitle,
        description: 'Balanced carbs, protein, and vegetables for steady energy.',
        calories: (targetCalories * 0.35).round(),
      ),
      DietMeal(
        mealType: 'Dinner',
        title: dinnerTitle,
        description: 'Lighter evening meal to support recovery and sleep.',
        calories: (targetCalories * 0.25).round(),
      ),
      DietMeal(
        mealType: 'Snack',
        title: 'Nuts or fruit snack',
        description: 'Small snack to avoid late hunger spikes.',
        calories: (targetCalories * 0.15).round(),
      ),
    ];
  }

  int targetCaloriesForProfile() {
    final profile = _ref.read(profileProvider).profile;
    final weight = profile.weightKg ?? 70;
    var target = (weight * 26).round();
    final goals = profile.healthGoals.map((goal) => goal.name.toLowerCase()).toList();
    if (goals.any((goal) => goal.contains('weight loss'))) target -= 250;
    if (goals.any((goal) => goal.contains('weight gain'))) target += 250;
    if (profile.age != null && profile.age! > 50) target -= 100;
    return target.clamp(1200, 3200);
  }

  int caloriesLoggedToday() {
    return caloriesLoggedForDate(DateTime.now());
  }

  int caloriesLoggedForDate(DateTime date) {
    final key = _dayKey(date);
    return state.foodLogs.where((log) => _dayKey(log.loggedAt) == key).fold<int>(0, (sum, item) => sum + item.calories);
  }

  List<double> calorieSeries(String range, DateTime selectedDate) {
    switch (range) {
      case 'weekly':
        return List<double>.generate(7, (index) {
          final date = DateUtils.dateOnly(selectedDate.subtract(Duration(days: 6 - index)));
          return caloriesLoggedForDate(date).toDouble();
        });
      case 'monthly':
        return List<double>.generate(8, (index) {
          final date = DateUtils.dateOnly(selectedDate.subtract(Duration(days: (7 - index) * 4)));
          final start = date.subtract(const Duration(days: 3));
          var sum = 0;
          for (var i = 0; i < 4; i++) {
            sum += caloriesLoggedForDate(start.add(Duration(days: i)));
          }
          return (sum / 4).toDouble();
        });
      default:
        return List<double>.generate(7, (index) {
          final date = DateUtils.dateOnly(selectedDate.subtract(Duration(days: 6 - index)));
          return caloriesLoggedForDate(date).toDouble();
        });
    }
  }

  int estimateCalories(String name, double portionAmount, String portionUnit) {
    final normalizedName = name.trim().toLowerCase();
    final food = _foodCalories[normalizedName];
    if (food == null || food.isEmpty) {
      return (portionAmount * 100).round().clamp(40, 1200);
    }

    final normalizedUnit = portionUnit.trim().toLowerCase();
    final matchedEntry = food.entries.firstWhere(
      (entry) => entry.key.toLowerCase() == normalizedUnit,
      orElse: () => food.entries.first,
    );
    return (matchedEntry.value * portionAmount).round();
  }

  List<String> supportedPortionUnitsFor(String name) {
    final units = _foodCalories[name.trim().toLowerCase()]?.keys.toList();
    if (units == null || units.isEmpty) {
      return const <String>['serving', '100 g', '100 ml', 'piece', 'cup'];
    }
    return units;
  }

  List<String> supportedFoods() {
    final foods = _foodCalories.keys.toList()..sort();
    return foods;
  }

  double habitCompletionRatioToday() {
    if (state.habits.isEmpty) return 0;
    final complete = state.habits.where((habit) => habit.isCompletedOn(_todayKey)).length;
    return complete / state.habits.length;
  }

  double exerciseCompletionRatioToday() {
    if (state.exercises.isEmpty) return 0;
    final complete = state.exercises.where((exercise) => exercise.isCompletedOn(_todayKey)).length;
    return complete / state.exercises.length;
  }

  List<double> weeklyHabitProgress() {
    return List<double>.generate(7, (index) {
      final date = DateUtils.dateOnly(DateTime.now().subtract(Duration(days: 6 - index)));
      final dayKey = _dayKey(date);
      if (state.habits.isEmpty) return 0;
      final complete = state.habits.where((habit) => habit.isCompletedOn(dayKey)).length;
      return complete / state.habits.length;
    });
  }

  List<double> weeklyExerciseProgress() {
    return List<double>.generate(7, (index) {
      final date = DateUtils.dateOnly(DateTime.now().subtract(Duration(days: 6 - index)));
      final dayKey = _dayKey(date);
      if (state.exercises.isEmpty) return 0;
      final complete = state.exercises.where((exercise) => exercise.isCompletedOn(dayKey)).length;
      return complete / state.exercises.length;
    });
  }

  List<String> buildRecommendations() {
    final profile = _ref.read(profileProvider).profile;
    final records = _ref.read(healthDocumentsProvider).records;
    final steps = _ref.read(healthMetricsStreamProvider).valueOrNull?.steps ?? 0;
    final items = <String>[];

    if (habitCompletionRatioToday() < 0.5 && state.habits.isNotEmpty) {
      items.add('Habit completion is below 50% today. Simplify the routine and protect one easy win before bedtime.');
    }
    if (steps < 4000 && profile.includeStepTracking) {
      items.add('Activity is low today. Add a 10 to 15 minute walk to improve movement consistency.');
    }
    if (records.any((record) => record.title.toLowerCase().contains('cholesterol'))) {
      items.add('Recent records mention cholesterol. Favor higher-fiber meals and lighter evening exercise sessions.');
    }
    if (profile.existingConditions.any((item) => item.toLowerCase().contains('diabetes'))) {
      items.add('Use balanced meals with consistent timing to support blood sugar stability.');
    }
    if (items.isEmpty) {
      items.add('You are on track. Keep habits small, meals balanced, and workouts consistent for adaptive progress.');
    }
    return items;
  }

  List<String> morningRoutine() {
    final profile = _ref.read(profileProvider).profile;
    return [
      'Hydrate after waking',
      if (profile.healthGoals.any((goal) => goal.name.toLowerCase().contains('weight'))) '5-minute mobility session',
      'Check today\'s top habit',
      'Eat a balanced breakfast',
    ];
  }

  List<String> eveningRoutine() {
    return [
      'Review habit checklist',
      'Log meals and total calories',
      'Mark exercise completion',
      'Prepare for consistent sleep timing',
    ];
  }

  List<List<PeriodLogEntry>> periodCycles() {
    if (state.periodLogs.isEmpty) return const <List<PeriodLogEntry>>[];
    final sorted = [...state.periodLogs]..sort((a, b) => a.date.compareTo(b.date));
    final cycles = <List<PeriodLogEntry>>[];
    var current = <PeriodLogEntry>[];
    for (final entry in sorted) {
      if (current.isEmpty) {
        current = [entry];
        continue;
      }
      final previous = current.last.date;
      final isContinuous = entry.date.difference(previous).inDays <= 1;
      if (isContinuous) {
        current.add(entry);
      } else {
        cycles.add(current);
        current = [entry];
      }
    }
    if (current.isNotEmpty) {
      cycles.add(current);
    }
    return cycles;
  }

  int averageCycleLength() {
    final cycles = periodCycles();
    if (cycles.length < 2) return 28;
    final starts = cycles.map((cycle) => cycle.first.date).toList()..sort();
    final diffs = <int>[];
    for (var i = 1; i < starts.length; i++) {
      diffs.add(starts[i].difference(starts[i - 1]).inDays);
    }
    if (diffs.isEmpty) return 28;
    return (diffs.reduce((a, b) => a + b) / diffs.length).round().clamp(21, 40);
  }

  int averagePeriodLength() {
    final cycles = periodCycles();
    if (cycles.isEmpty) return 5;
    return (cycles.map((cycle) => cycle.length).reduce((a, b) => a + b) / cycles.length).round().clamp(2, 10);
  }

  DateTime? nextExpectedPeriodDate() {
    final cycles = periodCycles();
    if (cycles.isEmpty) return null;
    final lastStart = cycles.last.first.date;
    return lastStart.add(Duration(days: averageCycleLength()));
  }

  List<double> cycleLengthsChart() {
    final cycles = periodCycles();
    if (cycles.length < 2) return const <double>[];
    final starts = cycles.map((cycle) => cycle.first.date).toList()..sort();
    final values = <double>[];
    for (var i = 1; i < starts.length; i++) {
      values.add(starts[i].difference(starts[i - 1]).inDays.toDouble());
    }
    return values;
  }

  List<PeriodCycleSummary> periodCycleSummaries() {
    final cycles = periodCycles();
    return cycles.reversed.map((cycle) {
      final lastEntry = cycle.last;
      return PeriodCycleSummary(
        startDate: cycle.first.date,
        endDate: cycle.last.date,
        days: cycle.length,
        flow: lastEntry.flow,
        mood: lastEntry.mood,
        cramps: lastEntry.cramps,
        notes: lastEntry.notes,
      );
    }).toList();
  }

  List<ExerciseEntry> _buildExercisePlan(String level) {
    final profile = _ref.read(profileProvider).profile;
    final conditions = profile.existingConditions.map((item) => item.toLowerCase()).toList();
    final lowImpact = conditions.any((item) => item.contains('heart') || item.contains('asthma'));
    final beginner = level == 'Beginner';

    return [
      ExerciseEntry(
        id: _id(),
        title: 'Brisk Walk',
        description: lowImpact ? 'Gentle paced walk with breathing control.' : 'Steady walk for cardio and consistency.',
        durationMinutes: beginner ? 15 : 25,
        focusArea: 'Cardio',
      ),
      ExerciseEntry(
        id: _id(),
        title: 'Home Mobility Flow',
        description: 'Joint-friendly stretches and mobility routine.',
        durationMinutes: 12,
        focusArea: 'Mobility',
      ),
      ExerciseEntry(
        id: _id(),
        title: 'Bodyweight Strength',
        description: beginner ? 'Chair squats, wall push-ups, and core activation.' : 'Squats, push-ups, lunges, and plank.',
        durationMinutes: beginner ? 15 : 25,
        focusArea: 'Strength',
        beginnerFriendly: true,
      ),
    ];
  }

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();
}

String _dayKey(DateTime date) => DateFormat('yyyy-MM-dd').format(DateUtils.dateOnly(date));

final lifestyleProvider = StateNotifierProvider<LifestyleController, LifestyleState>((ref) {
  return LifestyleController(ref, ref.watch(notificationsProvider));
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/hive_service.dart';
import '../domain/health_metrics.dart';

enum HomeMetricType { steps, heartRate, calories, water, sleep }

enum HomeMetricRange { daily, weekly, monthly }

class HomeMetricPoint {
  const HomeMetricPoint({
    required this.timestamp,
    this.steps = 0,
    this.heartRate = 0,
    this.calories = 0,
    this.waterMl = 0,
    this.sleepMinutes = 0,
  });

  final DateTime timestamp;
  final int steps;
  final int heartRate;
  final int calories;
  final int waterMl;
  final int sleepMinutes;

  HomeMetricPoint copyWith({
    DateTime? timestamp,
    int? steps,
    int? heartRate,
    int? calories,
    int? waterMl,
    int? sleepMinutes,
  }) {
    return HomeMetricPoint(
      timestamp: timestamp ?? this.timestamp,
      steps: steps ?? this.steps,
      heartRate: heartRate ?? this.heartRate,
      calories: calories ?? this.calories,
      waterMl: waterMl ?? this.waterMl,
      sleepMinutes: sleepMinutes ?? this.sleepMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.toIso8601String(),
        'steps': steps,
        'heartRate': heartRate,
        'calories': calories,
        'waterMl': waterMl,
        'sleepMinutes': sleepMinutes,
      };

  factory HomeMetricPoint.fromMap(Map<dynamic, dynamic> map) {
    return HomeMetricPoint(
      timestamp: DateTime.tryParse((map['timestamp'] ?? '').toString()) ?? DateTime.now(),
      steps: map['steps'] is num ? (map['steps'] as num).toInt() : 0,
      heartRate: map['heartRate'] is num ? (map['heartRate'] as num).toInt() : 0,
      calories: map['calories'] is num ? (map['calories'] as num).toInt() : 0,
      waterMl: map['waterMl'] is num ? (map['waterMl'] as num).toInt() : 0,
      sleepMinutes: map['sleepMinutes'] is num ? (map['sleepMinutes'] as num).toInt() : 0,
    );
  }
}

class HomeTargets {
  const HomeTargets({
    this.steps = 10000,
    this.calories = 2000,
    this.waterMl = 2500,
    this.sleepMinutes = 480,
  });

  final int steps;
  final int calories;
  final int waterMl;
  final int sleepMinutes;

  HomeTargets copyWith({
    int? steps,
    int? calories,
    int? waterMl,
    int? sleepMinutes,
  }) {
    return HomeTargets(
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      waterMl: waterMl ?? this.waterMl,
      sleepMinutes: sleepMinutes ?? this.sleepMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
        'steps': steps,
        'calories': calories,
        'waterMl': waterMl,
        'sleepMinutes': sleepMinutes,
      };

  factory HomeTargets.fromMap(Map<dynamic, dynamic> map) {
    return HomeTargets(
      steps: map['steps'] is num ? (map['steps'] as num).toInt() : 10000,
      calories: map['calories'] is num ? (map['calories'] as num).toInt() : 2000,
      waterMl: map['waterMl'] is num ? (map['waterMl'] as num).toInt() : 2500,
      sleepMinutes: map['sleepMinutes'] is num ? (map['sleepMinutes'] as num).toInt() : 480,
    );
  }
}

class HomeState {
  const HomeState({
    this.isLoading = true,
    this.targets = const HomeTargets(),
    this.points = const <HomeMetricPoint>[],
  });

  final bool isLoading;
  final HomeTargets targets;
  final List<HomeMetricPoint> points;

  HomeState copyWith({
    bool? isLoading,
    HomeTargets? targets,
    List<HomeMetricPoint>? points,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      targets: targets ?? this.targets,
      points: points ?? this.points,
    );
  }
}

class HomeController extends StateNotifier<HomeState> {
  HomeController() : super(const HomeState()) {
    _load();
  }

  static const _targetsKey = 'home_metric_targets';
  static const _pointsKey = 'home_metric_points';

  Future<void> _load() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    final rawTargets = box.get(_targetsKey);
    final rawPoints = box.get(_pointsKey, defaultValue: <dynamic>[]);
    final targets = rawTargets is Map
        ? HomeTargets.fromMap(Map<dynamic, dynamic>.from(rawTargets))
        : const HomeTargets();
    final points = (rawPoints as List)
        .whereType<Map>()
        .map((item) => HomeMetricPoint.fromMap(Map<dynamic, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    state = state.copyWith(isLoading: false, targets: targets, points: points);
  }

  Future<void> _save() async {
    final box = await HiveService.openBox(HiveService.healthBoxName);
    await box.put(_targetsKey, state.targets.toMap());
    await box.put(_pointsKey, state.points.map((item) => item.toMap()).toList());
  }

  Future<void> syncMetrics(HealthMetrics metrics, {int? sleepMinutes}) async {
    final updated = [...state.points];
    final index = updated.lastIndexWhere((item) => _isSameHour(item.timestamp, metrics.updatedAt));
    final existingForDay = snapshotForDate(metrics.updatedAt);
    final nextPoint = HomeMetricPoint(
      timestamp: metrics.updatedAt,
      steps: metrics.steps,
      heartRate: metrics.heartRate,
      calories: metrics.calories,
      waterMl: existingForDay?.waterMl ?? 0,
      sleepMinutes: sleepMinutes ?? existingForDay?.sleepMinutes ?? 0,
    );
    if (index >= 0) {
      updated[index] = nextPoint;
    } else {
      updated.add(nextPoint);
    }
    while (updated.length > 800) {
      updated.removeAt(0);
    }
    state = state.copyWith(points: updated);
    await _save();
  }

  Future<void> setWaterIntake(int waterMl, {DateTime? forDate}) async {
    await _updateDailyMetric(
      forDate ?? DateTime.now(),
      (point) => point.copyWith(waterMl: waterMl),
    );
  }

  Future<void> setSleepMinutes(int sleepMinutes, {DateTime? forDate}) async {
    await _updateDailyMetric(
      forDate ?? DateTime.now(),
      (point) => point.copyWith(sleepMinutes: sleepMinutes),
    );
  }

  Future<void> setTarget(HomeMetricType metric, int target) async {
    switch (metric) {
      case HomeMetricType.steps:
        state = state.copyWith(targets: state.targets.copyWith(steps: target));
        break;
      case HomeMetricType.calories:
        state = state.copyWith(targets: state.targets.copyWith(calories: target));
        break;
      case HomeMetricType.water:
        state = state.copyWith(targets: state.targets.copyWith(waterMl: target));
        break;
      case HomeMetricType.sleep:
        state = state.copyWith(targets: state.targets.copyWith(sleepMinutes: target));
        break;
      case HomeMetricType.heartRate:
        break;
    }
    await _save();
  }

  HomeMetricPoint? snapshotForDate(DateTime date) {
    final sameDay = state.points.where((item) => _isSameDay(item.timestamp, date)).toList();
    if (sameDay.isEmpty) return null;
    sameDay.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sameDay.last;
  }

  List<double> seriesFor(HomeMetricType metric, HomeMetricRange range, DateTime selectedDate) {
    switch (range) {
      case HomeMetricRange.daily:
        final dayPoints = state.points.where((item) => _isSameDay(item.timestamp, selectedDate)).toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        return dayPoints.map((item) => _metricValue(item, metric).toDouble()).toList();
      case HomeMetricRange.weekly:
        return List<double>.generate(7, (index) {
          final date = DateTime(selectedDate.year, selectedDate.month, selectedDate.day)
              .subtract(Duration(days: 6 - index));
          return _aggregateForDate(metric, date).toDouble();
        });
      case HomeMetricRange.monthly:
        final start = DateTime(selectedDate.year, selectedDate.month, 1);
        final days = DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
        return List<double>.generate(days, (index) {
          final date = start.add(Duration(days: index));
          return _aggregateForDate(metric, date).toDouble();
        });
    }
  }

  List<String> labelsFor(HomeMetricRange range, DateTime selectedDate, int itemCount) {
    switch (range) {
      case HomeMetricRange.daily:
        return List<String>.generate(itemCount, (index) {
          final dayPoints = state.points.where((item) => _isSameDay(item.timestamp, selectedDate)).toList()
            ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
          if (index < 0 || index >= dayPoints.length) return '';
          final point = dayPoints[index];
          return '${point.timestamp.hour.toString().padLeft(2, '0')}:00';
        });
      case HomeMetricRange.weekly:
        return List<String>.generate(7, (index) {
          final date = DateTime(selectedDate.year, selectedDate.month, selectedDate.day)
              .subtract(Duration(days: 6 - index));
          return ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
        });
      case HomeMetricRange.monthly:
        return List<String>.generate(itemCount, (index) => '${index + 1}');
    }
  }

  double progressFor(HomeMetricType metric, DateTime selectedDate) {
    final point = snapshotForDate(selectedDate);
    if (point == null) return 0;
    final target = targetFor(metric);
    if (target <= 0) return 0;
    return (_metricValue(point, metric) / target).clamp(0, 1);
  }

  int valueFor(HomeMetricType metric, DateTime selectedDate) {
    final point = snapshotForDate(selectedDate);
    return point == null ? 0 : _metricValue(point, metric);
  }

  int targetFor(HomeMetricType metric) {
    switch (metric) {
      case HomeMetricType.steps:
        return state.targets.steps;
      case HomeMetricType.calories:
        return state.targets.calories;
      case HomeMetricType.water:
        return state.targets.waterMl;
      case HomeMetricType.sleep:
        return state.targets.sleepMinutes;
      case HomeMetricType.heartRate:
        return 75;
    }
  }

  Future<void> _updateDailyMetric(
    DateTime date,
    HomeMetricPoint Function(HomeMetricPoint point) transform,
  ) async {
    final updated = [...state.points];
    final index = updated.lastIndexWhere((item) => _isSameDay(item.timestamp, date));
    final base = index >= 0
        ? updated[index]
        : HomeMetricPoint(timestamp: DateTime(date.year, date.month, date.day, DateTime.now().hour));
    final next = transform(base.copyWith(timestamp: DateTime.now()));
    if (index >= 0) {
      updated[index] = next;
    } else {
      updated.add(next);
    }
    updated.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    state = state.copyWith(points: updated);
    await _save();
  }

  int _aggregateForDate(HomeMetricType metric, DateTime date) {
    final dayPoints = state.points.where((item) => _isSameDay(item.timestamp, date)).toList();
    if (dayPoints.isEmpty) return 0;
    if (metric == HomeMetricType.heartRate) {
      final total = dayPoints.fold<int>(0, (sum, item) => sum + item.heartRate);
      return (total / dayPoints.length).round();
    }
    dayPoints.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return _metricValue(dayPoints.last, metric);
  }

  int _metricValue(HomeMetricPoint point, HomeMetricType metric) {
    switch (metric) {
      case HomeMetricType.steps:
        return point.steps;
      case HomeMetricType.heartRate:
        return point.heartRate;
      case HomeMetricType.calories:
        return point.calories;
      case HomeMetricType.water:
        return point.waterMl;
      case HomeMetricType.sleep:
        return point.sleepMinutes;
    }
  }

  bool _isSameHour(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day &&
        a.hour == b.hour;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

final homeProvider = StateNotifierProvider<HomeController, HomeState>((ref) {
  return HomeController();
});

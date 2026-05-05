import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/hive_service.dart';

enum HealthAlertType { medication, appointment, vaccination, system }

enum HealthAlertSeverity { info, warning, success }

class HealthAlertItem {
  const HealthAlertItem({
    required this.id,
    required this.title,
    required this.message,
    required this.scheduledAt,
    required this.type,
    required this.severity,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final DateTime scheduledAt;
  final HealthAlertType type;
  final HealthAlertSeverity severity;
  final bool isRead;

  HealthAlertItem copyWith({bool? isRead}) {
    return HealthAlertItem(
      id: id,
      title: title,
      message: message,
      scheduledAt: scheduledAt,
      type: type,
      severity: severity,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'scheduledAt': scheduledAt.toIso8601String(),
      'type': type.name,
      'severity': severity.name,
      'isRead': isRead,
    };
  }

  factory HealthAlertItem.fromMap(Map<dynamic, dynamic> map) {
    return HealthAlertItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      message: (map['message'] ?? '').toString(),
      scheduledAt: DateTime.tryParse((map['scheduledAt'] ?? '').toString()) ?? DateTime.now(),
      type: HealthAlertType.values.firstWhere(
        (e) => e.name == (map['type'] ?? 'system').toString(),
        orElse: () => HealthAlertType.system,
      ),
      severity: HealthAlertSeverity.values.firstWhere(
        (e) => e.name == (map['severity'] ?? 'info').toString(),
        orElse: () => HealthAlertSeverity.info,
      ),
      isRead: (map['isRead'] ?? false) as bool,
    );
  }
}

class HealthAlertsController extends StateNotifier<List<HealthAlertItem>> {
  HealthAlertsController() : super(const []) {
    unawaited(_load());
  }

  static const String _boxName = 'health_box';
  static const String _key = 'health_alert_items';

  Future<void> _load() async {
    final box = await HiveService.openBox(_boxName);
    final raw = box.get(_key, defaultValue: <dynamic>[]);
    final items = (raw as List);
    final parsed = items
        .map((e) {
          if (e is Map) {
            return HealthAlertItem.fromMap(Map<dynamic, dynamic>.from(e));
          }
          if (e is HealthAlertItem) return e;
          return null;
        })
        .whereType<HealthAlertItem>()
        .toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    state = parsed;
  }

  Future<void> _save() async {
    final box = await HiveService.openBox(_boxName);
    await box.put(_key, state.map((e) => e.toMap()).toList());
  }

  Future<void> addAlert(HealthAlertItem item) async {
    final next = [item, ...state];
    next.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    state = next.take(200).toList();
    await _save();
  }

  Future<void> markAllRead() async {
    state = state.map((e) => e.copyWith(isRead: true)).toList();
    await _save();
  }

  int unreadCount() => state.where((e) => !e.isRead).length;
}

final healthAlertsControllerProvider =
    StateNotifierProvider<HealthAlertsController, List<HealthAlertItem>>((ref) {
  return HealthAlertsController();
});

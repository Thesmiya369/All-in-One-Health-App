import 'dart:async';

import 'package:hive_flutter/hive_flutter.dart';

import 'hive_adapters.dart';

class HiveService {
  HiveService._();

  static const String authBoxName = 'auth_box';
  static const String healthBoxName = 'health_box';

  static bool _initialized = false;
  static Future<void>? _initFuture;

  static Future<void> initialize() {
    if (_initialized) return Future.value();
    _initFuture ??= _initializeInternal();
    return _initFuture!;
  }

  static Future<void> initializeForBackground() async {
    if (_initialized) return;
    await Hive.initFlutter();
    _registerAdapters();
    await _ensureBoxOpen(authBoxName);
    await _ensureBoxOpen(healthBoxName);
    _initialized = true;
  }

  static Future<void> _initializeInternal() async {
    await Hive.initFlutter();
    _registerAdapters();
    await Future.wait<dynamic>([
      _ensureBoxOpen(authBoxName),
      _ensureBoxOpen(healthBoxName),
    ]);
    _initialized = true;
  }

  static void _registerAdapters() {
    _registerAdapter(UserRoleAdapter());
    _registerAdapter(UserProfileAdapter());
    _registerAdapter(HealthMetricsAdapter());
  }

  static void _registerAdapter<T>(TypeAdapter<T> adapter) {
    if (!Hive.isAdapterRegistered(adapter.typeId)) {
      Hive.registerAdapter<T>(adapter);
    }
  }

  static Future<Box<dynamic>> _ensureBoxOpen(String boxName) async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return Hive.openBox<dynamic>(boxName);
  }

  static Future<Box<dynamic>> openBox(String boxName) async {
    await initialize();
    return _ensureBoxOpen(boxName);
  }
}

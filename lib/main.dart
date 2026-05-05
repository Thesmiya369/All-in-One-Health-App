import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'app_router.dart';
import 'core/storage/hive_service.dart';
import 'core/theme/app_theme.dart';
import 'services/notifications_service.dart';

const String backgroundSyncTask = 'background_health_sync';

Future<void> _initializeFirebaseIfSupported() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on UnsupportedError {
    // Firebase is not configured for this platform yet.
  }
}

/// 🔹 Workmanager background task
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    /// Initialize Firebase inside background isolate too
    await _initializeFirebaseIfSupported();

    await HiveService.initializeForBackground();

    final healthBox = await HiveService.openBox(HiveService.healthBoxName);
    final logs = (healthBox.get('sync_log', defaultValue: <String>[]) as List)
        .cast<String>();

    logs.insert(0, 'Background sync @ ${DateTime.now().toIso8601String()}');

    if (logs.length > 50) {
      logs.removeRange(50, logs.length);
    }

    await healthBox.put('sync_log', logs);
    return Future.value(true);
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /// 🔥 STEP 1 — Initialize Firebase FIRST
  await _initializeFirebaseIfSupported();

  /// 🔹 STEP 2 — Initialize Hive
  await HiveService.initialize();

  /// 🔹 STEP 3 — Setup background sync (Workmanager)
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  if (isMobile) {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: kDebugMode,
    );

    await Workmanager().registerPeriodicTask(
      'health_sync',
      backgroundSyncTask,
      frequency: const Duration(hours: 1),
      initialDelay: const Duration(minutes: 15),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  /// 🔹 STEP 4 — Notifications
  final notifications = NotificationsService();
  await notifications.init();

  /// 🔹 STEP 5 — Run app
  runApp(
    ProviderScope(
      overrides: [
        notificationsProvider.overrideWithValue(notifications),
      ],
      child: const HealthApp(),
    ),
  );
}

class HealthApp extends ConsumerWidget {
  const HealthApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'All-in-One Health',
      theme: AppTheme.light(),
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    );
  }
}

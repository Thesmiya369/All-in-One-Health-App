import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/health_service.dart';
import '../domain/health_metrics.dart';

class HealthRepository {
  final HealthService service;
  bool _started = false;

  HealthRepository(this.service);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await service.start();
  }

  Stream<HealthMetrics> get metricsStream => service.metricsStream;

  Future<HealthMetrics?> loadCached() => service.loadCachedMetrics();

  Future<StepsSummary> stepsSummary() => service.fetchStepsSummary();

  Future<void> requestPermissions() => service.requestPermissions();

  Future<void> refreshNow() => service.refreshNow();

  Future<List<String>> rawStepPoints() => service.fetchRawStepPoints();

  Future<int> sleepMinutes(DateTime date) => service.fetchSleepMinutes(date);
}

final healthServiceProvider = Provider<HealthService>((ref) => HealthService());

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(healthServiceProvider)),
);

final healthMetricsStreamProvider = StreamProvider<HealthMetrics>((ref) async* {
  final repo = ref.watch(healthRepositoryProvider);
  await repo.start();
  final cached = await repo.loadCached();
  if (cached != null) yield cached;
  yield* repo.metricsStream;
});

class HealthMetrics {
  final int heartRate;
  final int steps;
  final int calories;
  final int? bloodOxygen;
  final DateTime updatedAt;

  const HealthMetrics({
    required this.heartRate,
    required this.steps,
    required this.calories,
    this.bloodOxygen,
    required this.updatedAt,
  });
}

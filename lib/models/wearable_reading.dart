class WearableReading {
  final int? heartRate;
  final int? steps;
  final int? bloodOxygen;
  final DateTime timestamp;

  const WearableReading({
    this.heartRate,
    this.steps,
    this.bloodOxygen,
    required this.timestamp,
  });
}

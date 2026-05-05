import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_alerts_service.dart';
import '../../../services/notifications_service.dart';
import '../data/health_repository.dart';
import '../data/home_controller.dart';
import '../domain/health_metrics.dart';
import 'widgets/alert_card.dart';
import 'widgets/health_chart.dart';

final _lastHeartAlertProvider = StateProvider<DateTime?>((ref) => null);

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  HomeMetricRange _range = HomeMetricRange.daily;
  DateTime _selectedDate = DateTime.now();
  HomeMetricType? _expandedMetric;

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(healthMetricsStreamProvider);
    final homeState = ref.watch(homeProvider);
    final homeController = ref.read(homeProvider.notifier);
    final alerts = ref.watch(healthAlertsControllerProvider);

    ref.listen<AsyncValue<HealthMetrics>>(healthMetricsStreamProvider, (previous, next) async {
      final data = next.valueOrNull;
      if (data == null) return;
      final sleepMinutes = await ref.read(healthRepositoryProvider).sleepMinutes(DateTime.now());
      await ref.read(homeProvider.notifier).syncMetrics(data, sleepMinutes: sleepMinutes);

      final lastAlert = ref.read(_lastHeartAlertProvider);
      final now = DateTime.now();
      final tooHigh = data.heartRate >= 120;
      final tooLow = data.heartRate <= 45;
      final cooldownPassed = lastAlert == null || now.difference(lastAlert).inMinutes >= 10;
      if ((tooHigh || tooLow) && cooldownPassed) {
        ref.read(_lastHeartAlertProvider.notifier).state = now;
        await ref.read(notificationsProvider).showAbnormalHeartRate(data.heartRate);
      }
    });

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Home',
            subtitle: 'Your daily health progress, trends, targets, and alerts in one place.',
          ),
          const SizedBox(height: 16),
          metricsAsync.when(
            data: (_) => _metricSections(homeState, homeController),
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Unable to load live metrics right now.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text('$error', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600)),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => ref.read(healthRepositoryProvider).refreshNow(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _healthAlertsCard(alerts),
        ],
      ),
    );
  }

  Widget _metricSections(HomeState homeState, HomeController homeController) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactWidth = constraints.maxWidth >= 1100
            ? (constraints.maxWidth - 32) / 3
            : constraints.maxWidth >= 760
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _metricCard(
              type: HomeMetricType.steps,
              title: 'Steps',
              icon: Icons.directions_walk,
              value: homeController.valueFor(HomeMetricType.steps, _selectedDate),
              target: homeController.targetFor(HomeMetricType.steps),
              allowTarget: true,
              width: _expandedMetric == HomeMetricType.steps ? constraints.maxWidth : compactWidth,
            ),
            _metricCard(
              type: HomeMetricType.heartRate,
              title: 'Heart Rate',
              icon: Icons.favorite_border,
              value: homeController.valueFor(HomeMetricType.heartRate, _selectedDate),
              target: null,
              allowTarget: false,
              width: _expandedMetric == HomeMetricType.heartRate ? constraints.maxWidth : compactWidth,
            ),
            _metricCard(
              type: HomeMetricType.calories,
              title: 'Calories Burned',
              icon: Icons.local_fire_department_outlined,
              value: homeController.valueFor(HomeMetricType.calories, _selectedDate),
              target: homeController.targetFor(HomeMetricType.calories),
              allowTarget: true,
              width: _expandedMetric == HomeMetricType.calories ? constraints.maxWidth : compactWidth,
            ),
            _metricCard(
              type: HomeMetricType.water,
              title: 'Water Intake',
              icon: Icons.water_drop_outlined,
              value: homeController.valueFor(HomeMetricType.water, _selectedDate),
              target: homeController.targetFor(HomeMetricType.water),
              allowTarget: true,
              width: _expandedMetric == HomeMetricType.water ? constraints.maxWidth : compactWidth,
            ),
            _metricCard(
              type: HomeMetricType.sleep,
              title: 'Sleep',
              icon: Icons.bedtime_outlined,
              value: homeController.valueFor(HomeMetricType.sleep, _selectedDate),
              target: homeController.targetFor(HomeMetricType.sleep),
              allowTarget: true,
              width: _expandedMetric == HomeMetricType.sleep ? constraints.maxWidth : compactWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _metricCard({
    required HomeMetricType type,
    required String title,
    required IconData icon,
    required int value,
    required int? target,
    required bool allowTarget,
    required double width,
  }) {
    final homeController = ref.read(homeProvider.notifier);
    final progress = allowTarget ? homeController.progressFor(type, _selectedDate) : null;
    final isExpanded = _expandedMetric == type;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          setState(() {
            _expandedMetric = _expandedMetric == type ? null : type;
          });
        },
        child: GlassCard(
          color: isExpanded ? const Color(0xFFF7FBF8) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.sage100,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Icon(icon, color: AppColors.sage600, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _displayValue(type, value),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                allowTarget ? 'Target: ${_displayTarget(type, target ?? 0)}' : 'Tap to view trend',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage500),
              ),
              if (progress != null && !isExpanded) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: progress,
                    backgroundColor: AppColors.sage100,
                    color: AppColors.sage500,
                  ),
                ),
              ],
              if (isExpanded) ...[
                const SizedBox(height: 16),
                _metricSection(
                  type: type,
                  title: title,
                  icon: icon,
                  value: value,
                  target: target,
                  allowTarget: allowTarget,
                  onSecondaryAction: _secondaryActionFor(type),
                  secondaryLabel: _secondaryLabelFor(type),
                  nested: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricSection({
    required HomeMetricType type,
    required String title,
    required IconData icon,
    required int value,
    required int? target,
    required bool allowTarget,
    Future<void> Function()? onSecondaryAction,
    String? secondaryLabel,
    bool nested = false,
  }) {
    final homeController = ref.read(homeProvider.notifier);
    var series = homeController.seriesFor(type, _range, _selectedDate);
    if (series.isEmpty || series.every((item) => item == 0)) {
      series = _placeholderSeriesFor(value);
    }
    var labels = homeController.labelsFor(_range, _selectedDate, series.length);
    if (labels.isEmpty) {
      labels = _placeholderLabels(series.length);
    }
    final progress = allowTarget ? homeController.progressFor(type, _selectedDate) : null;
    final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.sage600),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (allowTarget)
                TextButton(
                  onPressed: () => _openTargetDialog(type, target ?? 0),
                  child: const Text('Set Target'),
                ),
              if (onSecondaryAction != null)
                FilledButton.tonal(
                  onPressed: onSecondaryAction,
                  child: Text(secondaryLabel ?? 'Update'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _displayValue(type, value),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _summaryFor(type, value, target),
            style: const TextStyle(color: AppColors.sage700),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress,
                backgroundColor: AppColors.sage100,
                color: AppColors.sage500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Target: ${_displayTarget(type, target ?? 0)} | Progress: ${(progress * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final item in HomeMetricRange.values)
                ChoiceChip(
                  label: Text(_rangeLabel(item)),
                  selected: _range == item,
                  onSelected: (_) => setState(() => _range = item),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(DateFormat('dd MMM yyyy').format(_selectedDate)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: HealthChart(
              values: series,
              labels: labels,
              emptyLabel: 'No ${title.toLowerCase()} data available for this range.',
            ),
          ),
          if (_isPreviewSeries(series, value)) ...[
            const SizedBox(height: 10),
            Text(
              'Showing a preview curve until more ${title.toLowerCase()} history is collected.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
            ),
          ],
        ],
      );
    if (nested) {
      return content;
    }
    return GlassCard(child: content);
  }

  Widget _healthAlertsCard(List<HealthAlertItem> alerts) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                'Health Alerts',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (alerts.isEmpty)
            const AlertCard(
              text: 'No alerts yet. Add medication, appointments, or vaccinations to get reminders.',
              type: AlertType.info,
            ),
          for (final alert in alerts.take(3)) ...[
            AlertCard(
              text: '${alert.title}: ${alert.message}',
              type: _mapSeverityToAlertType(alert.severity),
            ),
            const SizedBox(height: 10),
          ],
          const AlertCard(
            text: 'Appointment reminder: Dr. Smith - General Checkup on Feb 5, 2026 at 10:00 AM.',
            type: AlertType.warning,
          ),
          const SizedBox(height: 10),
          const AlertCard(
            text: 'Appointment reminder: Blood Work on Feb 6, 2026 at 8:30 AM.',
            type: AlertType.info,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.push('/notifications'),
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Open Notifications'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTargetDialog(HomeMetricType type, int currentTarget) async {
    final controller = TextEditingController(text: currentTarget.toString());
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Target'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Target value'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final target = int.tryParse(controller.text.trim());
              if (target == null || target <= 0) return;
              await ref.read(homeProvider.notifier).setTarget(type, target);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _openWaterDialog() async {
    final homeController = ref.read(homeProvider.notifier);
    final controller = TextEditingController(
      text: homeController.valueFor(HomeMetricType.water, _selectedDate).toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Water Intake'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Water intake (ml)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 0) return;
              await ref.read(homeProvider.notifier).setWaterIntake(value, forDate: _selectedDate);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _openSleepDialog() async {
    final homeController = ref.read(homeProvider.notifier);
    final controller = TextEditingController(
      text: homeController.valueFor(HomeMetricType.sleep, _selectedDate).toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sleep Duration'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Sleep duration (minutes)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 0) return;
              await ref.read(homeProvider.notifier).setSleepMinutes(value, forDate: _selectedDate);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  String _displayValue(HomeMetricType type, int value) {
    switch (type) {
      case HomeMetricType.steps:
        return '$value steps';
      case HomeMetricType.heartRate:
        return '$value bpm';
      case HomeMetricType.calories:
        return '$value kcal';
      case HomeMetricType.water:
        return '$value ml';
      case HomeMetricType.sleep:
        final hours = value / 60;
        return '${hours.toStringAsFixed(1)} h';
    }
  }

  String _displayTarget(HomeMetricType type, int value) {
    switch (type) {
      case HomeMetricType.sleep:
        return '${(value / 60).toStringAsFixed(1)} h';
      case HomeMetricType.water:
        return '$value ml';
      case HomeMetricType.calories:
        return '$value kcal';
      case HomeMetricType.steps:
        return '$value steps';
      case HomeMetricType.heartRate:
        return '$value bpm';
    }
  }

  String _summaryFor(HomeMetricType type, int value, int? target) {
    final date = DateFormat('dd MMM yyyy').format(_selectedDate);
    switch (type) {
      case HomeMetricType.steps:
        return 'On $date you walked $value steps${target == null ? '' : ' toward a ${target.toString()} step target'}.'; 
      case HomeMetricType.heartRate:
        return 'On $date your recorded heart rate summary is $value bpm.';
      case HomeMetricType.calories:
        return 'On $date you burned $value active calories${target == null ? '' : ' toward a ${target.toString()} kcal target'}.'; 
      case HomeMetricType.water:
        return 'On $date you logged $value ml of water${target == null ? '' : ' toward a ${target.toString()} ml target'}.'; 
      case HomeMetricType.sleep:
        return 'On $date your sleep total is ${(value / 60).toStringAsFixed(1)} hours${target == null ? '' : ' toward a ${(target / 60).toStringAsFixed(1)} hour target'}.'; 
    }
  }

  String _rangeLabel(HomeMetricRange range) {
    switch (range) {
      case HomeMetricRange.daily:
        return 'Daily';
      case HomeMetricRange.weekly:
        return 'Weekly';
      case HomeMetricRange.monthly:
        return 'Monthly';
    }
  }

  List<double> _placeholderSeriesFor(int value) {
    final base = value > 0 ? value.toDouble() : 1.0;
    switch (_range) {
      case HomeMetricRange.daily:
        return <double>[base * 0.4, base * 0.6, base * 0.8, base];
      case HomeMetricRange.weekly:
        return <double>[base * 0.3, base * 0.45, base * 0.55, base * 0.7, base * 0.82, base * 0.9, base];
      case HomeMetricRange.monthly:
        return List<double>.generate(8, (index) => base * (0.35 + (index * 0.08)));
    }
  }

  List<String> _placeholderLabels(int count) {
    switch (_range) {
      case HomeMetricRange.daily:
        return List<String>.generate(count, (index) => '${(index + 1) * 6}:00');
      case HomeMetricRange.weekly:
        return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      case HomeMetricRange.monthly:
        return List<String>.generate(count, (index) => '${index + 1}');
    }
  }

  bool _isPreviewSeries(List<double> series, int value) {
    if (series.isEmpty) return false;
    final last = value > 0 ? value.toDouble() : 1;
    return (series.last - last).abs() < 0.0001 && series.length <= 8;
  }

  AlertType _mapSeverityToAlertType(HealthAlertSeverity severity) {
    switch (severity) {
      case HealthAlertSeverity.warning:
        return AlertType.warning;
      case HealthAlertSeverity.success:
        return AlertType.success;
      case HealthAlertSeverity.info:
      default:
        return AlertType.info;
    }
  }

  String _titleFor(HomeMetricType type) {
    switch (type) {
      case HomeMetricType.steps:
        return 'Steps';
      case HomeMetricType.heartRate:
        return 'Heart Rate';
      case HomeMetricType.calories:
        return 'Calories Burned';
      case HomeMetricType.water:
        return 'Water Intake';
      case HomeMetricType.sleep:
        return 'Sleep';
    }
  }

  IconData _iconFor(HomeMetricType type) {
    switch (type) {
      case HomeMetricType.steps:
        return Icons.directions_walk;
      case HomeMetricType.heartRate:
        return Icons.favorite_border;
      case HomeMetricType.calories:
        return Icons.local_fire_department_outlined;
      case HomeMetricType.water:
        return Icons.water_drop_outlined;
      case HomeMetricType.sleep:
        return Icons.bedtime_outlined;
    }
  }

  Future<void> Function()? _secondaryActionFor(HomeMetricType type) {
    switch (type) {
      case HomeMetricType.water:
        return _openWaterDialog;
      case HomeMetricType.sleep:
        return _openSleepDialog;
      case HomeMetricType.steps:
      case HomeMetricType.heartRate:
      case HomeMetricType.calories:
        return null;
    }
  }

  String? _secondaryLabelFor(HomeMetricType type) {
    switch (type) {
      case HomeMetricType.water:
        return 'Log Water';
      case HomeMetricType.sleep:
        return 'Set Sleep';
      case HomeMetricType.steps:
      case HomeMetricType.heartRate:
      case HomeMetricType.calories:
        return null;
    }
  }
}

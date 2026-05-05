import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_alerts_service.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(healthAlertsControllerProvider);
    final warningAlerts = alerts.where((e) => e.severity == HealthAlertSeverity.warning).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Report Oversight',
            subtitle: 'Live report and alert review based on current app data.',
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Critical Health Alerts',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (warningAlerts.isEmpty)
                  const Text('No warning-level alerts are pending.')
                else
                  for (final alert in warningAlerts.take(10)) ...[
                    _AlertTile(alert: alert),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder(
            future: HiveService.openBox(HiveService.healthBoxName),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const GlassCard(child: CircularProgressIndicator());
              }
              final box = snapshot.data!;
              final logs = (box.get('sync_log', defaultValue: <String>[]) as List).cast<String>();
              return GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync Audit Trail',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    if (logs.isEmpty)
                      const Text('No sync logs available yet.')
                    else
                      for (final log in logs.take(12)) ...[
                        Text(log, style: const TextStyle(color: AppColors.sage700)),
                        const SizedBox(height: 6),
                      ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert});

  final HealthAlertItem alert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(alert.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(alert.message, style: const TextStyle(color: AppColors.sage700)),
          const SizedBox(height: 6),
          Text(
            alert.scheduledAt.toIso8601String(),
            style: const TextStyle(color: AppColors.sage600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

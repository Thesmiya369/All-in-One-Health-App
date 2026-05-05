import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/health_alerts_service.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(healthAlertsControllerProvider);

    // Opening notifications marks all as read (clears icon badge).
    if (alerts.any((e) => !e.isRead)) {
      Future.microtask(() => ref.read(healthAlertsControllerProvider.notifier).markAllRead());
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Notifications Center',
            subtitle: 'Medication, appointment, and vaccination alerts.',
          ),
          const SizedBox(height: 16),
          if (alerts.isEmpty)
            const GlassCard(
              child: Text('No alerts yet. Once you schedule items, reminders appear here.'),
            ),
          for (final item in alerts) ...[
            GlassCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: _dotColor(item.severity),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            Text(
                              DateFormat('dd MMM, hh:mm a').format(item.scheduledAt),
                              style: const TextStyle(color: AppColors.sage600, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(item.message, style: const TextStyle(color: AppColors.sage700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  static Color _dotColor(HealthAlertSeverity severity) {
    switch (severity) {
      case HealthAlertSeverity.warning:
        return AppColors.warning;
      case HealthAlertSeverity.success:
        return AppColors.emerald500;
      case HealthAlertSeverity.info:
      default:
        return AppColors.info;
    }
  }
}

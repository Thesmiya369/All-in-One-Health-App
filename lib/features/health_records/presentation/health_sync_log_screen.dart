import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';

class HealthSyncLogScreen extends StatelessWidget {
  const HealthSyncLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: HiveService.openBox(HiveService.healthBoxName),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final box = snapshot.data!;
        final logs = (box.get('sync_log', defaultValue: <String>[]) as List).cast<String>();

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Health Sync Log',
                subtitle: 'Latest background and live sync events.',
              ),
              const SizedBox(height: 16),
              if (logs.isEmpty)
                GlassCard(
                  child: Text(
                    'No sync events yet. Start the app or connect a wearable to generate logs.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
                  ),
                )
              else
                for (final item in logs) ...[
                  GlassCard(
                    child: Row(
                      children: [
                        const Icon(Icons.sync, color: AppColors.sage600),
                        const SizedBox(width: 12),
                        Expanded(child: Text(item)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    );
  }
}

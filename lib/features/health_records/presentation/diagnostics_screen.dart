import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../dashboard/data/health_repository.dart';
import '../../../services/health_connect_service.dart';

class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  List<String> _rawPoints = [];
  String _summary = 'Not checked yet.';

  Future<void> _checkSteps() async {
    final summary = await ref.read(healthRepositoryProvider).stepsSummary();
    setState(() {
      _summary = 'Steps total: ${summary.total} - Points: ${summary.points}';
    });
  }

  Future<void> _loadRawPoints() async {
    final points = await ref.read(healthRepositoryProvider).rawStepPoints();
    setState(() {
      _rawPoints = points;
    });
  }

  Future<void> _copyRawPoints() async {
    if (_rawPoints.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _rawPoints.join('\n')));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied raw points to clipboard.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Diagnostics',
            subtitle: 'Health Connect status, permissions, and raw data checks.',
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(healthRepositoryProvider).requestPermissions();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Permissions requested.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.security),
                      label: const Text('Request Permissions'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(healthRepositoryProvider).refreshNow();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Sync requested.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.sync),
                      label: const Text('Sync Now'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await ref.read(healthConnectProvider).openHealthConnectSettings();
                        if (mounted && !ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Health Connect is not available on this device.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.health_and_safety_outlined),
                      label: const Text('Health Connect'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await ref.read(healthConnectProvider).openGoogleFit();
                        if (mounted && !ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Google Fit is not available on this device.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.directions_run),
                      label: const Text('Google Fit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Steps Summary', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Text(_summary, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _checkSteps,
                  icon: const Icon(Icons.analytics),
                  label: const Text('Check Steps'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Raw Step Points', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    TextButton(onPressed: _copyRawPoints, child: const Text('Copy')),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _loadRawPoints,
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Load Raw Points'),
                ),
                const SizedBox(height: 12),
                if (_rawPoints.isEmpty)
                  Text('No raw points loaded.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600))
                else
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      itemCount: _rawPoints.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(_rawPoints[index], style: const TextStyle(fontSize: 12)),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/health_alerts_service.dart';
import '../../bluetooth/presentation/device_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import 'admin_controller.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final settings = ref.watch(adminSettingsProvider);
    final usersAsync = ref.watch(adminUsersProvider);
    final deviceState = ref.watch(deviceControllerProvider);
    final alerts = ref.watch(healthAlertsControllerProvider);
    final userCount = usersAsync.valueOrNull?.length ?? 0;
    final criticalAlerts = alerts.where((e) => e.severity == HealthAlertSeverity.warning).length;
    final liveDevices = deviceState.isConnected ? 1 : 0;
    final unstableDevices = deviceState.isConnected && deviceState.rssi != null && deviceState.rssi! < -80 ? 1 : 0;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Admin Control Room',
            subtitle: 'Monitor the platform, review user operations, and manage system controls.',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.sage900,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'ADMIN',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
          if (!(authState.user?.isAdmin ?? false))
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'You do not have admin access. Contact support to elevate your role.',
                style: TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.sage900, AppColors.sage700],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.sage900.withOpacity(0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Operations Overview',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Use this space to review platform health, triage user issues, and control device sync behavior.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.86),
                      ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    _AdminMetricCard(
                      label: 'Active users',
                      value: userCount.toString(),
                      note: usersAsync.isLoading ? 'Loading...' : 'From local storage',
                    ),
                    _AdminMetricCard(
                      label: 'Flagged accounts',
                      value: settings.flaggedUsers.length.toString(),
                      note: settings.flaggedUsers.isEmpty ? 'Queue clear' : 'Needs review',
                    ),
                    _AdminMetricCard(
                      label: 'Live device feeds',
                      value: liveDevices.toString(),
                      note: unstableDevices > 0 ? '$unstableDevices unstable' : 'Stable',
                    ),
                    _AdminMetricCard(
                      label: 'Critical alerts',
                      value: criticalAlerts.toString(),
                      note: criticalAlerts > 0 ? 'Escalate now' : 'No critical alerts',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 950;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          _adminQueueCard(context, ref, settings),
                          const SizedBox(height: 16),
                          _auditTimelineCard(context, settings),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          _systemControlsCard(context, ref, settings),
                          const SizedBox(height: 16),
                          _quickActionsCard(context),
                        ],
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  _systemControlsCard(context, ref, settings),
                  const SizedBox(height: 16),
                  _adminQueueCard(context, ref, settings),
                  const SizedBox(height: 16),
                  _auditTimelineCard(context, settings),
                  const SizedBox(height: 16),
                  _quickActionsCard(context),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _systemControlsCard(BuildContext context, WidgetRef ref, AdminSettings settings) {
    return GlassCard(
      color: const Color(0xFFF6FBF8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('System Controls', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'These switches affect security, report release, and wearable sync policy.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 16),
          _toggleRow(
            'Two-factor authentication',
            'Require second-factor login for privileged access.',
            settings.twoFactor,
            (value) => ref.read(adminSettingsProvider.notifier).setTwoFactor(value),
          ),
          _toggleRow(
            'Audit logging',
            'Capture all admin actions in the security trail.',
            settings.auditLogging,
            (value) => ref.read(adminSettingsProvider.notifier).setAuditLogging(value),
          ),
          _toggleRow(
            'Maintenance mode',
            'Temporarily restrict user-side write operations.',
            settings.maintenanceMode,
            (value) => ref.read(adminSettingsProvider.notifier).setMaintenanceMode(value),
          ),
          _toggleRow(
            'Device sync enabled',
            'Allow wearable ingestion and health aggregation jobs.',
            settings.deviceSyncEnabled,
            (value) => ref.read(adminSettingsProvider.notifier).setDeviceSyncEnabled(value),
          ),
          _toggleRow(
            'Auto-approve reports',
            'Publish non-critical reports without manual review.',
            settings.autoApproveReports,
            (value) => ref.read(adminSettingsProvider.notifier).setAutoApproveReports(value),
          ),
        ],
      ),
    );
  }

  Widget _adminQueueCard(BuildContext context, WidgetRef ref, AdminSettings settings) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Review Queue', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Accounts and operations waiting for admin attention.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 16),
          if (settings.flaggedUsers.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.sage50,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.sage200),
              ),
              child: const Text('Queue is clear. No pending admin actions right now.'),
            )
          else
            for (final user in settings.flaggedUsers) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.sage200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(user.email, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                            ],
                          ),
                        ),
                        _statusBadge(user.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Role request: ${user.role}', style: const TextStyle(color: AppColors.sage700)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton(
                          onPressed: () {
                            ref.read(adminSettingsProvider.notifier).resolveUserIssue(user.email);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${user.name} approved by admin.')),
                            );
                          },
                          style: FilledButton.styleFrom(backgroundColor: AppColors.sage700),
                          child: const Text('Approve'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Reviewing full profile for ${user.name}.')),
                            );
                          },
                          child: const Text('Inspect'),
                        ),
                        TextButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${user.name} marked for follow-up.')),
                            );
                          },
                          child: const Text('Escalate'),
                        ),
                      ],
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

  Widget _auditTimelineCard(BuildContext context, AdminSettings settings) {
    return GlassCard(
      color: const Color(0xFFF9FBFD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Audit Timeline', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Recent operational and security events.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.sage600),
          ),
          const SizedBox(height: 16),
          if (settings.auditEvents.isEmpty)
            const Text(
              'No audit events captured yet.',
              style: TextStyle(color: AppColors.sage600),
            ),
          for (final event in settings.auditEvents) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: _severityColor(event.severity),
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
                            child: Text(event.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text(event.timestamp, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(event.detail, style: const TextStyle(color: AppColors.sage700)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _quickActionsCard(BuildContext context) {
    return GlassCard(
      color: const Color(0xFFFFFBF4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quick Admin Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _actionTile(
            context,
            icon: Icons.people_alt_outlined,
            title: 'Review user escalations',
            subtitle: 'Open the flagged accounts queue and clear pending requests.',
          ),
          const SizedBox(height: 10),
          _actionTile(
            context,
            icon: Icons.health_and_safety_outlined,
            title: 'Validate device integrations',
            subtitle: 'Inspect wearable sync incidents and connection health.',
          ),
          const SizedBox(height: 10),
          _actionTile(
            context,
            icon: Icons.policy_outlined,
            title: 'Export audit trail',
            subtitle: 'Generate a compliance snapshot for recent admin activity.',
          ),
        ],
      ),
    );
  }

  Widget _toggleRow(String label, String caption, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.sage200),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.sage900, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(caption, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sage100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.sage700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title opened for admin review.')),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.sage200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.sage100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.sage700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.sage500),
          ],
        ),
      ),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'warning':
        return AppColors.warning;
      case 'success':
        return AppColors.emerald500;
      case 'info':
      default:
        return AppColors.info;
    }
  }
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(note, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

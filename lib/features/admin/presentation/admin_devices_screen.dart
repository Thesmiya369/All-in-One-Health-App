import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../bluetooth/presentation/device_controller.dart';

class AdminDevicesScreen extends ConsumerWidget {
  const AdminDevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceState = ref.watch(deviceControllerProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Device Monitoring',
            subtitle: 'Monitor wearable scanning, active device state, and last received vitals.',
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Integration Status', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _row('Scanner state', deviceState.isScanning ? 'Scanning' : 'Idle'),
                _row('Connection', deviceState.isConnected ? 'Connected' : 'Disconnected'),
                _row('Connected device', deviceState.connectedDeviceName ?? 'None'),
                _row('Mode', 'Native'),
                _row('Signal', deviceState.rssi == null ? '--' : '${deviceState.rssi} dBm'),
                _row('Last status', deviceState.status),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Last Reading', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _row('Heart rate', '${deviceState.latestReading?.heartRate ?? '--'} bpm'),
                _row('Steps', '${deviceState.latestReading?.steps ?? '--'}'),
                _row('Blood oxygen', '${deviceState.latestReading?.bloodOxygen ?? '--'}%'),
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
                    Text('Admin Device Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: deviceState.isScanning
                          ? null
                          : () => ref.read(deviceControllerProvider.notifier).scanDevices(),
                      icon: const Icon(Icons.search),
                      label: const Text('Run Scan'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (deviceState.devices.isEmpty)
                  const Text('No discovered devices yet. Run a scan to populate the monitor.')
                else
                  for (final device in deviceState.devices) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.watch, color: AppColors.sage600),
                      title: Text(device.name),
                      subtitle: Text('${device.id} - RSSI ${device.signalStrength}${device.isMock ? ' - Mock' : ''}'),
                    ),
                    const Divider(),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: AppColors.sage600)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

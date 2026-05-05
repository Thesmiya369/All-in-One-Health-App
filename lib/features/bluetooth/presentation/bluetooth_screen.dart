import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../services/device_service.dart';
import 'device_controller.dart';

class BluetoothScreen extends ConsumerWidget {
  const BluetoothScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceControllerProvider);
    final controller = ref.read(deviceControllerProvider.notifier);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Device Management',
            subtitle: 'Manage paired wearables, discovery readiness, and connection activity.',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 420,
                child: _connectedDevicesCard(state),
              ),
              SizedBox(
                width: 420,
                child: _connectionStatsCard(context, ref, state),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    await controller.enableBluetooth();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ref.read(deviceControllerProvider).status)),
                      );
                    }
                  },
                  icon: const Icon(Icons.bluetooth_searching),
                  label: const Text('Enable Bluetooth'),
                ),
                OutlinedButton.icon(
                  onPressed: state.isScanning
                      ? null
                      : () async {
                          await controller.scanDevices();
                          if (context.mounted && ref.read(deviceControllerProvider).error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(ref.read(deviceControllerProvider).error!)),
                            );
                          }
                        },
                  icon: const Icon(Icons.radar_outlined),
                  label: Text(state.isScanning ? 'Scanning...' : 'Bluetooth Scan'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await controller.requestLocationAccess();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ref.read(deviceControllerProvider).status)),
                      );
                    }
                  },
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Location Access'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showPairingHelp(context),
                  icon: const Icon(Icons.help_outline),
                  label: const Text('Pairing Help'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connected Device Management',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (state.devices.isEmpty)
                  _emptyMessage(
                    context,
                    'No devices are currently listed. Run a Bluetooth scan after enabling Bluetooth and location access.',
                  )
                else
                  Column(
                    children: [
                      for (final device in state.devices)
                        _ManagedDeviceTile(device: device),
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
                Text(
                  'Pairing Guidance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _guidanceRow('1', 'Enable Bluetooth and grant location permission on the phone.'),
                _guidanceRow('2', 'Put the wearable into pairing or discoverable mode.'),
                _guidanceRow('3', 'Run Bluetooth Scan and connect from the managed device list.'),
                _guidanceRow('4', 'If the watch uses an OEM app, complete pairing there first, then return here.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Companion Apps & Health Platforms',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _infoPanel(
                  title: 'Integration workflow',
                  value:
                      'Many wearables sync through their companion app first, then share data onward through health platforms when supported.',
                  icon: Icons.sync_alt_outlined,
                ),
                const SizedBox(height: 12),
                _guidanceRow('1', 'Pair the wearable in its official companion app if the device depends on vendor-managed setup.'),
                _guidanceRow('2', 'Enable Health Connect or third-party sharing inside the companion app when the option is available.'),
                _guidanceRow('3', 'Keep Bluetooth, background sync, and permissions enabled for stable syncing.'),
                _guidanceRow('4', 'Use direct Bluetooth connection here only when the wearable exposes services to third-party apps.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _connectedDevicesCard(DeviceState state) {
    final connectedName = state.connectedDeviceName;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle(title: 'Connected Devices'),
          const SizedBox(height: 12),
          if (connectedName == null)
            _infoPanel(
              title: 'No active connection',
              value: 'Connect a wearable from the device list to see it here.',
            )
          else
            _infoPanel(
              title: connectedName,
              value: 'Currently connected',
              icon: Icons.watch,
            ),
          const SizedBox(height: 16),
          const _CardTitle(title: 'Connection History'),
          const SizedBox(height: 12),
          if (state.connectionHistory.isEmpty)
            const Text('No recent connections yet.')
          else
            Column(
              children: [
                for (final entry in state.connectionHistory)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _historyTile(entry: entry),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _connectionStatsCard(BuildContext context, WidgetRef ref, DeviceState state) {
    final controller = ref.read(deviceControllerProvider.notifier);
    final deviceService = ref.watch(deviceServiceProvider);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle(title: 'Connection Stats'),
          const SizedBox(height: 12),
          StreamBuilder(
            stream: deviceService.adapterStateStream,
            builder: (context, snapshot) {
              final adapterState = snapshot.data?.name ?? 'unknown';
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _statChip('Bluetooth', adapterState),
                  _statChip('Status', state.status),
                  _statChip('Signal', state.rssi == null ? '--' : '${state.rssi} dBm'),
                  _statChip('Services', state.services.length.toString()),
                  _statChip(
                    'Last scan',
                    state.lastScanAt == null ? 'Not yet' : DateFormat('dd MMM, hh:mm a').format(state.lastScanAt!),
                  ),
                ],
              );
            },
          ),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(
              state.error!,
              style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
            ),
          ],
          if (state.isConnected) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                await controller.disconnectDevice();
              },
              icon: const Icon(Icons.link_off),
              label: const Text('Disconnect Device'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyMessage(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.sage700),
    );
  }

  Widget _guidanceRow(String step, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage500,
              shape: BoxShape.circle,
            ),
            child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _historyTile({required DeviceConnectionRecord entry}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: AppColors.sage600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.deviceName, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  '${entry.status} • ${DateFormat('dd MMM yyyy, hh:mm a').format(entry.connectedAt)}',
                  style: const TextStyle(color: AppColors.sage700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoPanel({required String title, required String value, IconData icon = Icons.devices_other}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FBF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sage200),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.sage600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(color: AppColors.sage700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value) {
    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.sage100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.sage600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  void _showPairingHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pairing Help'),
        content: const Text(
          'Enable Bluetooth and location first, place the wearable in pairing mode, and run a scan here. '
          'If the wearable requires an official companion app, complete initial pairing there before returning to Device Management.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ManagedDeviceTile extends ConsumerWidget {
  const _ManagedDeviceTile({required this.device});

  final DeviceScanResult device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceControllerProvider);
    final controller = ref.read(deviceControllerProvider.notifier);
    final isConnected = state.connectedDeviceName == device.name && state.isConnected;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
            child: const Icon(Icons.watch, color: AppColors.sage700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'ID: ${device.id} • RSSI ${device.signalStrength}${device.isMock ? ' • Demo' : ''}',
                  style: const TextStyle(color: AppColors.sage700),
                ),
              ],
            ),
          ),
          if (isConnected)
            const Chip(label: Text('Connected'))
          else
            FilledButton.tonal(
              onPressed: state.isConnecting
                  ? null
                  : () async {
                      await controller.connectDevice(device);
                      final refreshed = ref.read(deviceControllerProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(refreshed.error ?? 'Connected to ${device.name}')),
                        );
                      }
                    },
              child: Text(state.isConnecting ? 'Connecting...' : 'Connect'),
            ),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

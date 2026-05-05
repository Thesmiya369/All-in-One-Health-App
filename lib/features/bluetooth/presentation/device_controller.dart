import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/wearable_reading.dart';
import '../../../services/bluetooth_service.dart';
import '../../../services/device_service.dart';

class DeviceState {
  final List<DeviceScanResult> devices;
  final WearableReading? latestReading;
  final String status;
  final int? rssi;
  final List<BleServiceInfo> services;
  final List<DeviceConnectionRecord> connectionHistory;
  final bool isScanning;
  final bool isConnecting;
  final bool isConnected;
  final bool isMockMode;
  final String? connectedDeviceName;
  final DateTime? lastScanAt;
  final String? error;

  const DeviceState({
    this.devices = const [],
    this.latestReading,
    this.status = 'Ready to scan for devices.',
    this.rssi,
    this.services = const [],
    this.connectionHistory = const [],
    this.isScanning = false,
    this.isConnecting = false,
    this.isConnected = false,
    this.isMockMode = false,
    this.connectedDeviceName,
    this.lastScanAt,
    this.error,
  });

  DeviceState copyWith({
    List<DeviceScanResult>? devices,
    WearableReading? latestReading,
    String? status,
    int? rssi,
    List<BleServiceInfo>? services,
    List<DeviceConnectionRecord>? connectionHistory,
    bool? isScanning,
    bool? isConnecting,
    bool? isConnected,
    bool? isMockMode,
    String? connectedDeviceName,
    DateTime? lastScanAt,
    String? error,
    bool clearError = false,
    bool clearLatestReading = false,
    bool clearRssi = false,
    bool clearConnectedDeviceName = false,
    bool clearLastScanAt = false,
  }) {
    return DeviceState(
      devices: devices ?? this.devices,
      latestReading: clearLatestReading ? null : (latestReading ?? this.latestReading),
      status: status ?? this.status,
      rssi: clearRssi ? null : (rssi ?? this.rssi),
      services: services ?? this.services,
      connectionHistory: connectionHistory ?? this.connectionHistory,
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      isConnected: isConnected ?? this.isConnected,
      isMockMode: isMockMode ?? this.isMockMode,
      connectedDeviceName: clearConnectedDeviceName ? null : (connectedDeviceName ?? this.connectedDeviceName),
      lastScanAt: clearLastScanAt ? null : (lastScanAt ?? this.lastScanAt),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DeviceConnectionRecord {
  const DeviceConnectionRecord({
    required this.deviceName,
    required this.deviceId,
    required this.connectedAt,
    required this.status,
  });

  final String deviceName;
  final String deviceId;
  final DateTime connectedAt;
  final String status;
}

class DeviceController extends StateNotifier<DeviceState> {
  DeviceController(this._service) : super(const DeviceState()) {
    _subscriptions = <StreamSubscription<dynamic>>[
      _service.readingsStream.listen((reading) {
        state = state.copyWith(latestReading: reading);
      }),
      _service.statusStream.listen((message) {
        state = state.copyWith(status: message);
      }),
      _service.rssiStream.listen((value) {
        state = state.copyWith(rssi: value);
      }),
      _service.servicesStream.listen((items) {
        state = state.copyWith(services: items);
      }),
    ];
  }

  final DeviceService _service;
  late final List<StreamSubscription<dynamic>> _subscriptions;

  Future<void> scanDevices() async {
    state = state.copyWith(isScanning: true, clearError: true, status: 'Scanning for nearby devices...');
    try {
      final devices = await _service.scanForDevices();
      state = state.copyWith(
        devices: devices,
        isScanning: false,
        lastScanAt: DateTime.now(),
        status: devices.isEmpty ? 'No devices found.' : 'Select a device to connect.',
      );
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        status: 'Device scan failed.',
      );
    }
  }

  Future<void> connectDevice(DeviceScanResult device) async {
    state = state.copyWith(isConnecting: true, clearError: true);
    try {
      await _service.connectDevice(device);
      final reading = await _service.fetchHealthData();
      state = state.copyWith(
        isConnecting: false,
        isConnected: true,
        isMockMode: false,
        connectedDeviceName: device.name,
        latestReading: reading,
        connectionHistory: [
          DeviceConnectionRecord(
            deviceName: device.name,
            deviceId: device.id,
            connectedAt: DateTime.now(),
            status: 'Connected',
          ),
          ...state.connectionHistory.where((item) => item.deviceId != device.id),
        ].take(6).toList(),
        status: 'Connected to ${device.name}.',
      );
    } catch (e) {
      state = state.copyWith(
        isConnecting: false,
        isConnected: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        status: 'Connection failed.',
      );
    }
  }

  Future<void> disconnectDevice() async {
    await _service.disconnectDevice();
    state = state.copyWith(
      isConnected: false,
      isMockMode: false,
      services: const [],
      status: 'Disconnected.',
      clearConnectedDeviceName: true,
      clearRssi: true,
    );
  }

  Future<void> refreshHealthData() async {
    try {
      final reading = await _service.fetchHealthData();
      state = state.copyWith(latestReading: reading, clearError: true);
    } catch (e) {
      state = state.copyWith(error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> enableBluetooth() async {
    state = state.copyWith(clearError: true, status: 'Checking Bluetooth...');
    final enabled = await _service.ensureBluetoothEnabled();
    state = state.copyWith(
      status: enabled ? 'Bluetooth is enabled.' : 'Bluetooth could not be enabled from the app.',
    );
  }

  Future<void> requestLocationAccess() async {
    state = state.copyWith(clearError: true, status: 'Checking location access...');
    final granted = await _service.requestLocationAccess();
    state = state.copyWith(
      status: granted ? 'Location access is available.' : 'Location access is still required.',
    );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _service.dispose();
    super.dispose();
  }
}

final deviceServiceProvider = Provider<DeviceService>(
  (ref) => DeviceService(ref.watch(bluetoothServiceProvider)),
);

final deviceControllerProvider = StateNotifierProvider<DeviceController, DeviceState>(
  (ref) => DeviceController(ref.watch(deviceServiceProvider)),
);

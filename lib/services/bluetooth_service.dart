import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fblue;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/wearable_reading.dart';

class BluetoothService {
  final StreamController<List<ScanResult>> _scanResults = StreamController.broadcast();
  final StreamController<WearableReading> _readings = StreamController.broadcast();
  final StreamController<String> _status = StreamController.broadcast();
  final StreamController<int?> _rssi = StreamController.broadcast();
  final StreamController<List<BleServiceInfo>> _services = StreamController.broadcast();
  Timer? _mockTimer;
  bool _isScanning = false;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  Timer? _rssiTimer;
  BluetoothDevice? _connectedDevice;
  String? _lastDeviceId;

  WearableReading _latest = WearableReading(timestamp: DateTime.now());

  Stream<List<ScanResult>> get scanResults => _scanResults.stream;
  Stream<WearableReading> get readings => _readings.stream;
  Stream<String> get status => _status.stream;
  Stream<int?> get rssi => _rssi.stream;
  Stream<List<BleServiceInfo>> get services => _services.stream;
  Stream<BluetoothAdapterState> get adapterState => FlutterBluePlus.adapterState;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  Future<bool> ensureBluetoothEnabled() async {
    if (!_isMobilePlatform()) {
      _status.add('Bluetooth controls are available on supported mobile devices.');
      return false;
    }
    final granted = await _requestBluetoothPermissions();
    if (!granted) return false;
    try {
      await FlutterBluePlus.turnOn();
    } catch (_) {
      // Some devices do not support programmatic enable.
    }
    final state = await FlutterBluePlus.adapterState.first;
    final isOn = state == BluetoothAdapterState.on;
    _status.add(isOn ? 'Bluetooth is enabled.' : 'Bluetooth is still turned off.');
    return isOn;
  }

  Future<bool> requestLocationAccess() async {
    if (!_isMobilePlatform()) {
      _status.add('Location controls are available on supported mobile devices.');
      return false;
    }
    final status = await Permission.locationWhenInUse.request();
    if (status.isGranted) {
      _status.add('Location access granted.');
      return true;
    }
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    _status.add('Location access is required for reliable Bluetooth discovery.');
    return false;
  }

  Future<bool> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    if (!_isMobilePlatform()) {
      _scanResults.add([]);
      _startMockReadings();
      return true;
    }
    if (_isScanning) return true;
    final granted = await _requestBluetoothPermissions();
    if (!granted) return false;
    try {
      await FlutterBluePlus.turnOn();
    } catch (_) {
      // Ignore if device does not support programmatic enable.
    }
    final state = await FlutterBluePlus.adapterState.first;
    if (state != BluetoothAdapterState.on) {
      _status.add('Bluetooth is off');
      return false;
    }
    _isScanning = true;
    await FlutterBluePlus.stopScan();
    await Future.delayed(const Duration(milliseconds: 300));
    await FlutterBluePlus.startScan(timeout: timeout);
    _scanSub?.cancel();
    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      _scanResults.add(results);
    });
    Future.delayed(timeout).then((_) async {
      await stopScan();
    });
    return true;
  }

  Future<void> stopScan() async {
    if (!_isMobilePlatform()) return;
    if (!_isScanning) return;
    await FlutterBluePlus.stopScan();
    _isScanning = false;
  }

  Future<void> connect(BluetoothDevice device) async {
    if (!_isMobilePlatform()) return;
    _status.add('Connecting to ${device.platformName.isNotEmpty ? device.platformName : device.remoteId.str}...');
    await _requestBluetoothPermissions();
    try {
      await stopScan();
      await Future.delayed(const Duration(milliseconds: 300));
      await device.connect(autoConnect: false);
      _connectedDevice = device;
      _lastDeviceId = device.remoteId.str;
      _status.add('Connected');
      try {
        await device.requestMtu(185);
      } catch (_) {}
      await _discoverAndSubscribe(device);
      _startRssiPolling(device);
    } catch (e) {
      _status.add('Connection failed: $e');
    }
  }

  Future<void> disconnect(BluetoothDevice device) async {
    if (!_isMobilePlatform()) return;
    await device.disconnect();
    _status.add('Disconnected');
    _connectedDevice = null;
    _services.add([]);
    _rssi.add(null);
    _rssiTimer?.cancel();
  }

  Future<void> _discoverAndSubscribe(BluetoothDevice device) async {
    final btServices = await device.discoverServices();
    _services.add(_mapServices(btServices));
    for (final service in btServices) {
      for (final characteristic in service.characteristics) {
        if (characteristic.properties.notify && _isSupportedCharacteristic(characteristic.uuid)) {
          try {
            await characteristic.setNotifyValue(true);
            characteristic.value.listen((value) {
              final updated = _parseCharacteristic(characteristic.uuid, value);
              if (updated != null) {
                _latest = updated;
                _readings.add(_latest);
              }
            });
          } catch (e) {
            _status.add('Notify failed: $e');
          }
        }
      }
    }
  }

  bool _isSupportedCharacteristic(Guid uuid) {
    final short = uuid.toString().toLowerCase();
    return short.contains('2a37') || short.contains('2a5f') || short.contains('2a53') || short.contains('2ac5');
  }

  WearableReading? _parseCharacteristic(Guid uuid, List<int> value) {
    final now = DateTime.now();
    final short = uuid.toString().toLowerCase();

    if (short.contains('2a37')) {
      // Heart Rate Measurement
      final bpm = _parseHeartRate(value);
      return WearableReading(
        heartRate: bpm,
        steps: _latest.steps,
        bloodOxygen: _latest.bloodOxygen,
        timestamp: now,
      );
    }

    if (short.contains('2a5f')) {
      // Pulse Oximetry Continuous Measurement (SpO2)
      final spo2 = _parseSpO2(value);
      return WearableReading(
        heartRate: _latest.heartRate,
        steps: _latest.steps,
        bloodOxygen: spo2,
        timestamp: now,
      );
    }

    if (short.contains('2ac5') || short.contains('2a53')) {
      // Step Count (if exposed) or RSC Measurement
      final steps = _parseUnsignedInt(value);
      return WearableReading(
        heartRate: _latest.heartRate,
        steps: steps,
        bloodOxygen: _latest.bloodOxygen,
        timestamp: now,
      );
    }

    return null;
  }

  int _parseHeartRate(List<int> value) {
    if (value.isEmpty) return 0;
    final flags = value[0];
    final isUint16 = (flags & 0x01) != 0;
    if (isUint16 && value.length >= 3) {
      return value[1] | (value[2] << 8);
    }
    if (value.length >= 2) return value[1];
    return 0;
  }

  int _parseSpO2(List<int> value) {
    if (value.length < 2) return 0;
    // SpO2 is typically SFLOAT (0x2A5F), use first two bytes as uint16 scaled by 0.1
    final raw = value[0] | (value[1] << 8);
    return (raw / 10).round();
  }

  int _parseUnsignedInt(List<int> value) {
    if (value.isEmpty) return 0;
    final bytes = Uint8List.fromList(value);
    final data = ByteData.sublistView(bytes);
    if (value.length >= 4) return data.getUint32(0, Endian.little);
    if (value.length >= 2) return data.getUint16(0, Endian.little);
    return data.getUint8(0);
  }

  void dispose() {
    _mockTimer?.cancel();
    _scanSub?.cancel();
    _adapterSub?.cancel();
    _rssiTimer?.cancel();
    _status.close();
    _rssi.close();
    _services.close();
    _scanResults.close();
    _readings.close();
  }

  Future<bool> _requestBluetoothPermissions() async {
    final results = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
    final denied = results.values.any((status) => status.isDenied || status.isPermanentlyDenied);
    if (denied) {
      await openAppSettings();
      return false;
    }
    return true;
  }

  bool _isMobilePlatform() {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  void _startMockReadings() {
    _mockTimer ??= Timer.periodic(const Duration(seconds: 3), (_) {
      final now = DateTime.now();
      final seed = now.second % 10;
      _readings.add(
        WearableReading(
          heartRate: 68 + seed,
          steps: 4200 + seed * 20,
          bloodOxygen: 96 + (seed % 3),
          timestamp: now,
        ),
      );
    });
  }

  void _startRssiPolling(BluetoothDevice device) {
    _rssiTimer?.cancel();
    _rssiTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        final value = await device.readRssi();
        _rssi.add(value);
      } catch (_) {}
    });
  }

  List<BleServiceInfo> _mapServices(List<fblue.BluetoothService> services) {
    return services
        .map(
          (service) => BleServiceInfo(
            uuid: service.uuid.toString(),
            characteristics: service.characteristics
                .map(
                  (c) => BleCharacteristicInfo(
                    uuid: c.uuid.toString(),
                    properties: _propsString(c),
                  ),
                )
                .toList(),
          ),
        )
        .toList();
  }

  String _propsString(BluetoothCharacteristic c) {
    final props = <String>[];
    if (c.properties.read) props.add('read');
    if (c.properties.write) props.add('write');
    if (c.properties.writeWithoutResponse) props.add('writeNoRsp');
    if (c.properties.notify) props.add('notify');
    if (c.properties.indicate) props.add('indicate');
    return props.join(', ');
  }
}

final bluetoothServiceProvider = Provider<BluetoothService>((ref) => BluetoothService());

class BleServiceInfo {
  final String uuid;
  final List<BleCharacteristicInfo> characteristics;

  BleServiceInfo({required this.uuid, required this.characteristics});
}

class BleCharacteristicInfo {
  final String uuid;
  final String properties;

  BleCharacteristicInfo({required this.uuid, required this.properties});
}

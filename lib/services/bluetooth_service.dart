import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/sensor_reading.dart';
import '../providers/api_provider.dart';
import '../providers/history_provider.dart';
import '../providers/transport_provider.dart';

/// ================= BLUETOOTH STATUS =================

enum BluetoothStatus {
  connecting,
  connected,
  disconnected,
  error,
}

final bluetoothStatusProvider =
StateProvider<BluetoothStatus>((ref) => BluetoothStatus.connecting);

/// ================= PROVIDERS =================

final bluetoothServiceProvider = Provider<BluetoothService>((ref) {
  final service = BluetoothService(ref);
  service.start();
  ref.onDispose(service.dispose);
  return service;
});

final sensorStreamProvider =
StreamProvider<SensorReading>((ref) async* {
  final service = ref.watch(bluetoothServiceProvider);
  yield* service.sensorStream;
});

/// ================= SERVICE =================

class BluetoothService {
  BluetoothService(this.ref);

  final Ref ref;

  BluetoothConnection? _connection;
  final _controller = StreamController<SensorReading>.broadcast();

  Stream<SensorReading> get sensorStream => _controller.stream;

  String _buffer = '';
  bool _connecting = false;

  /// ================= START =================

  Future<void> start() async {
    await _connect();
  }

  /// ================= RETRY =================

  Future<void> retryConnection() async {
    print('[BT] Retry requested');
    await _disconnect();
    await _connect();
  }

  /// ================= CONNECT =================

  Future<void> _connect() async {
    if (_connecting) return;
    _connecting = true;

    ref.read(bluetoothStatusProvider.notifier).state =
        BluetoothStatus.connecting;

    try {
      final devices =
      await FlutterBluetoothSerial.instance.getBondedDevices();

      for (final device in devices) {
        if (device.name == 'ESP32_WaterNode') {
          _connection =
          await BluetoothConnection.toAddress(device.address);

          print('[BT] Connected to ESP32_WaterNode');

          ref.read(bluetoothStatusProvider.notifier).state =
              BluetoothStatus.connected;

          _connection!.input!.listen(
            _onDataReceived,
            onDone: () {
              print('[BT] Connection closed');
              ref.read(bluetoothStatusProvider.notifier).state =
                  BluetoothStatus.disconnected;
            },
            onError: (e) {
              print('[BT] Connection error: $e');
              ref.read(bluetoothStatusProvider.notifier).state =
                  BluetoothStatus.error;
            },
          );

          _connecting = false;
          return;
        }
      }

      print('[BT] ESP32_WaterNode not paired');
      ref.read(bluetoothStatusProvider.notifier).state =
          BluetoothStatus.disconnected;
    } catch (e) {
      print('[BT] Connection failed: $e');
      ref.read(bluetoothStatusProvider.notifier).state =
          BluetoothStatus.error;
    } finally {
      _connecting = false;
    }
  }

  /// ================= RECEIVE =================

  void _onDataReceived(Uint8List data) {
    final chunk = utf8.decode(data);
    print('[BT] RX CHUNK: $chunk');

    _buffer += chunk;

    while (_buffer.contains('{') && _buffer.contains('}')) {
      final start = _buffer.indexOf('{');
      final end = _buffer.indexOf('}', start);

      if (end == -1) break;

      final jsonStr = _buffer.substring(start, end + 1);
      _buffer = _buffer.substring(end + 1);

      print('[BT] RX JSON COMPLETE: $jsonStr');
      _handleJson(jsonStr);
    }
  }

  /// ================= PARSE + LOG =================

  void _handleJson(String jsonStr) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonStr);

      final reading = SensorReading(
        ph: (data['ph'] as num).toDouble(),
        turbidity: (data['turbidity'] as num).toDouble(),
        time: DateTime.now(),
        doLevel: 12,
        restock: data['restock'] == true,
        temperature: (data['temperature'] as num).toDouble(),
      );

      // 🔹 Log
      print(
        '[LOG] pH=${reading.ph}, '
            'Turbidity=${reading.turbidity}, '
            'Time=${reading.time}',
      );

      // 🔹 UI stream
      _controller.add(reading);

      // 🔹 Local history
      ref.read(historyProvider.notifier).add(reading);

      // 🔥🔥🔥 NEW: SEND TO CLOUD API 🔥🔥🔥
      ref.read(apiServiceProvider).postReading(
        sensorId: 'esp32-sim-1',
        farmId: 'pond-B',
        temperature: reading.temperature,
        turbidity: reading.turbidity,
        ph: reading.ph,
        timestamp: reading.time,
      );

    } catch (e) {
      print('[BT] JSON parse error: $e');
    }
  }


  /// ================= SEND =================

  void sendCommand(String cmd) {
    if (_connection != null && _connection!.isConnected) {
      print('[BT] TX: $cmd');
      _connection!.output.add(utf8.encode('$cmd\n'));
    } else {
      print('[BT] Cannot send, not connected');
    }
  }
  void setTransportMode(TransportMode mode) {
    if (_connection != null && _connection!.isConnected) {
      final cmd = mode == TransportMode.wifiOnly
          ? 'mode:wifi'
          : 'mode:auto';

      sendCommand(cmd);
    }
  }

  /// ================= DISCONNECT =================

  Future<void> _disconnect() async {
    try {
      await _connection?.close();
    } catch (_) {}
    _connection = null;
  }

  /// ================= CLEANUP =================

  void dispose() {
    print('[BT] Disposing BluetoothService');
    _disconnect();
    _controller.close();
  }
}

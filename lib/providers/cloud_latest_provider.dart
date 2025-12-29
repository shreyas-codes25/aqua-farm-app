import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/alert_item.dart';
import '../models/sensor_reading.dart';
import '../services/api_endpoints.dart';
import 'active_pond_provider.dart';
import 'alerts_provider.dart';

final cloudLatestProvider =
StreamProvider.autoDispose<SensorReading>((ref) {
  final api = ApiService();
  final farmId = ref.watch(activePondProvider); // 👈 dynamic

  return Stream.periodic(
    const Duration(seconds: 5),
  ).asyncMap((_) async {
    print("here");
    final data = await api.getLatest(farmId: farmId);

    final reading = SensorReading(
      ph: (data['ph'] as num).toDouble(),
      turbidity: (data['turbidity'] as num).toDouble(),
      temperature: (data['temperature'] as num).toDouble(),
      doLevel: data['doLevel'] != null
          ? (data['doLevel'] as num).toDouble()
          : 0,
      restock: data['restock'] == true,
      time: DateTime.parse(data['timestamp']),
    );

    // ================= ALERT LOGIC =================
    print(reading.restock);
    final alertsNotifier = ref.read(alertsProvider.notifier);
    final existingAlerts = ref.read(alertsProvider);

    void addAlertOnce(String type, String action) {
      final alreadyExists = existingAlerts.any(
            (a) =>
        a.type == type &&
            DateTime.now().difference(a.time).inMinutes < 10,
      );

      if (!alreadyExists) {
        alertsNotifier.add(
          AlertItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            type: type,
            time: DateTime.now(),
            actionTaken: action,
            acknowledged: false,
          ),
        );
      }
    }

    // 🔴 RESTOCK ALERT
    if (reading.restock) {
      addAlertOnce(
        'RESTOCK REQUIRED ${reading.time}',
        'Please refill feeder',
      );
    }

    // 🔴 pH ALERT
    print(reading.ph);
    if (reading.ph < 6.0) {
      print("LOW PH");
      addAlertOnce(
        'pH LOW ${reading.time}',
        'Increase pH level',
      );
    } else if (reading.ph > 9.0) {
      print("HIGH PH");
      addAlertOnce(
        'pH HIGH ${reading.time}',
        'Reduce pH level',
      );
    }

    // 🔴 TURBIDITY ALERT
    if (reading.turbidity > 80) {
      addAlertOnce(
        'HIGH TURBIDITY ${reading.time}',
        'Check water filtration',
      );
    }
    // 🔴 TEMPERATURE ALERT
    if (reading.temperature > 32.0) {
      addAlertOnce(
        'TEMPERATURE HIGH ${reading.time}',
        'Reduce water temperature',
      );
    } else if (reading.temperature < 15.0) {
      addAlertOnce(
        'TEMPERATURE LOW ${reading.time}',
        'Increase water temperature',
      );
    }


    return reading;
  });
});

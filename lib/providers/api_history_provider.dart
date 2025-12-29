import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../services/api_service.dart';
import '../models/sensor_reading.dart';

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

/// Fetch last N readings (used for charts)
final apiHistoryProvider =
FutureProvider.autoDispose<List<SensorReading>>((ref) async {
  final api = ref.read(apiServiceProvider);

  // Adjust as needed
  const farmId = 'pond-B';
  const count = 100;

  final raw = await api.getLastN(
    farmId: farmId,
    count: count,
  );

  return raw.map<SensorReading>((e) {
    return SensorReading(
      ph: (e['ph'] as num).toDouble(),
      turbidity: (e['turbidity'] as num).toDouble(),
      temperature: (e['temperature'] as num).toDouble(),
      doLevel: e['doLevel'] != null
          ? (e['doLevel'] as num).toDouble()
          : 0,
      restock:e['restock'] == true ,
      time: DateTime.parse(e['timestamp']),
    );
  }).toList();
});

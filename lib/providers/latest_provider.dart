import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sensor_reading.dart';
import 'api_provider.dart';


final latestReadingProvider =
FutureProvider.family<SensorReading, String>((ref, farmId) async {
  return ref
      .read(readingsRepositoryProvider)
      .fetchLatest(farmId);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sensor_reading.dart';
import 'api_provider.dart';

final historyApiProvider =
FutureProvider.family<List<SensorReading>, Map<String, String>>(
        (ref, params) async {
      return ref.read(readingsRepositoryProvider).fetchHistory(
        farmId: params['farmId']!,
        from: params['from']!,
        to: params['to']!,
      );
    });

import '../services/api_endpoints.dart';
import '../models/sensor_reading.dart';
import '../models/alert_item.dart';

class ReadingsRepository {
  final ApiService _api;

  ReadingsRepository(this._api);

  // ---------------- LATEST ----------------
  Future<SensorReading> fetchLatest(String farmId) async {
    final json = await _api.getLatest(farmId: farmId);
    return SensorReading.fromApi(json);
  }

  // ---------------- HISTORY ----------------
  Future<List<SensorReading>> fetchHistory({
    required String farmId,
    required String from,
    required String to,
  }) async {
    final list = await _api.getHistory(
      farmId: farmId,
      fromDate: from,
      toDate: to,
    );

    return list.map((e) => SensorReading.fromApi(e)).toList();
  }

  // ---------------- LAST N ----------------
  Future<List<SensorReading>> fetchLastN({
    required String farmId,
    required int count,
  }) async {
    final list = await _api.getLastN(
      farmId: farmId,
      count: count,
    );

    return list.map((e) => SensorReading.fromApi(e)).toList();
  }

  // ---------------- ALERTS ----------------
  Future<List<AlertItem>> fetchAlerts() async {
    final list = await _api.getAlerts();
    return list.map((e) => AlertItem.fromApi(e)).toList();
  }
}

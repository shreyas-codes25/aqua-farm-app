import 'dart:convert';
import 'package:http/http.dart' as http;

/// =======================
/// API BASE CONFIG
/// =======================

class ApiConfig {
  // Main domain
  static const String baseUrl =
      'https://v32v4xlddi.execute-api.eu-north-1.amazonaws.com/prod';

  // ESP POST endpoint (separate lambda)
  static const String postReadingUrl =
      'https://re1b87qs3l.execute-api.eu-north-1.amazonaws.com/prod/readings';
}

/// =======================
/// API SERVICE
/// =======================

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // -------------------------------------------------
  // POST SENSOR DATA (ESP / Flutter)
  // -------------------------------------------------
  Future<bool> postReading({
    required String sensorId,
    required String farmId,
    required double temperature,
    required double turbidity,
    required double ph,
    required DateTime timestamp,
  }) async {
    final body = {
      "sensorId": sensorId,
      "farmId": farmId,
      "temperature": temperature,
      "turbidity": turbidity,
      "ph": ph,
      "timestamp": timestamp.toUtc().toIso8601String(),
    };

    final response = await _client.post(
      Uri.parse(ApiConfig.postReadingUrl),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }

  // -------------------------------------------------
  // GET LATEST READING
  // -------------------------------------------------
  Future<Map<String, dynamic>> getLatest({
    required String farmId,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/latest?farmId=$farmId',
    );

    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch latest reading');
    }

    return jsonDecode(response.body);
  }

  // -------------------------------------------------
  // GET HISTORY (DATE RANGE)
  // -------------------------------------------------
  Future<List<dynamic>> getHistory({
    required String farmId,
    required String fromDate, // yyyy-MM-dd
    required String toDate,   // yyyy-MM-dd
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/history'
          '?farmId=$farmId&from=$fromDate&to=$toDate',
    );

    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch history');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  // -------------------------------------------------
  // GET LAST N READINGS
  // -------------------------------------------------
  Future<List<dynamic>> getLastN({
    required String farmId,
    required int count,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/last?farmId=$farmId&count=$count',
    );

    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch last $count readings');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  // -------------------------------------------------
  // GET ALERTS
  // -------------------------------------------------
  Future<List<dynamic>> getAlerts() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/alerts');

    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch alerts');
    }

    return jsonDecode(response.body) as List<dynamic>;
  }

  void dispose() {
    _client.close();
  }
}

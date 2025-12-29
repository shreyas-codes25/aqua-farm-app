import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/alert_item.dart';
import 'api_endpoints.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // ================= ALERTS =================

  Future<List<AlertItem>> fetchAlerts() async {
    final res = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/alerts'),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to fetch alerts');
    }

    final List data = jsonDecode(res.body);
    return data.map((e) => AlertItem.fromApi(e)).toList();
  }

  Future<void> acknowledgeAlert(String id) async {
    final res = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/alerts/acknowledge'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': id}),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to acknowledge alert');
    }
  }

  // ================= HISTORY =================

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

  // ================= CLEANUP =================

  void dispose() {
    _client.close();
  }
}

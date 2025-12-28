import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/alert_item.dart';

class ApiService {
  static const String baseUrl =
      'https://v32v4xlddi.execute-api.eu-north-1.amazonaws.com/prod';

  /// GET alerts
  static Future<List<AlertItem>> fetchAlerts() async {
    final res = await http.get(Uri.parse('$baseUrl/alerts'));

    final List data = jsonDecode(res.body);
    return data.map((e) => AlertItem.fromApi(e)).toList();
  }

  /// ACK alert
  static Future<void> acknowledgeAlert(String id) async {
    await http.post(
      Uri.parse('$baseUrl/alerts/acknowledge'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': id}),
    );
  }
}

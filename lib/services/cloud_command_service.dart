import 'dart:convert';
import 'package:http/http.dart' as http;

class CloudCommandService {
  static const String _baseUrl =
      'https://bthdzi7mzg32kcoz6ovrfhuquu0iwhih.lambda-url.eu-north-1.on.aws';

  /// Send command to ESP32 via cloud
  static Future<bool> sendCommand(String command) async {
    final uri = Uri.parse('$_baseUrl/?action=write');

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'action': command,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

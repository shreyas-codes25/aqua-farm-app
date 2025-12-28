import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../services/bluetooth_service.dart';

class WifiConfigScreen extends ConsumerStatefulWidget {
  const WifiConfigScreen({super.key});

  @override
  ConsumerState<WifiConfigScreen> createState() => _WifiConfigScreenState();
}

class _WifiConfigScreenState extends ConsumerState<WifiConfigScreen> {
  final _ssidController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSending = false;

  @override
  void dispose() {
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _sendWifiCredentials() async {
    final ssid = _ssidController.text.trim();
    final password = _passwordController.text;

    if (ssid.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('SSID and Password required')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      // 🔵 Bluetooth command format
      // ESP expects: WIFI:ssid,password
      final payload = 'wifi:ssid=$ssid;pass=$password';


      ref.read(bluetoothServiceProvider).sendCommand(payload);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wi-Fi credentials sent to ESP')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send Wi-Fi credentials: $e')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configure Wi-Fi'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Wi-Fi Credentials',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _ssidController,
              decoration: const InputDecoration(
                labelText: 'Wi-Fi SSID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.wifi),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Wi-Fi Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: _isSending
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.send),
                label: Text(_isSending ? 'Sending...' : 'Send to ESP'),
                onPressed: _isSending ? null : _sendWifiCredentials,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Note:\n'
                  '• ESP must be connected via Bluetooth\n'
                  '• Credentials are sent securely\n'
                  '• ESP will reboot after connecting',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/control_providers.dart';
import '../services/bluetooth_service.dart';

class ControlPanelScreen extends ConsumerWidget {
  const ControlPanelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pump = ref.watch(pumpProvider);
    final aerator = ref.watch(aeratorProvider);
    final bt = ref.read(bluetoothServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Control Panel')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manual Controls',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            // ---------- PUMP ----------
            // _buildControlTile(
            //   title: 'Water Pump',
            //   value: pump,
            //   icon: Icons.water,
            //   onChanged: (v) {
            //     // ref.read(pumpProvider.notifier).state = v;
            //     // bt.sendCommand('pump');
            //   },
            // ),

            const SizedBox(height: 12),

            // ---------- AERATOR (future) ----------
            _buildControlTile(
              title: 'Aerator',
              value: aerator,
              icon: Icons.air,
              onChanged: (v) {
                ref.read(pumpProvider.notifier).state = v;
                ref.read(aeratorProvider.notifier).state = v;
                bt.sendCommand('pump');
              },

            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            const Text(
              'Feeding Controls',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.restaurant),
                    label: const Text('Feed'),
                    onPressed: () {
                      bt.sendCommand('feed');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                    onPressed: () {
                      bt.sendCommand('reset');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlTile({
    required String title,
    required bool value,
    required IconData icon,
    required Function(bool) onChanged,
  }) {
    return Card(
      elevation: 3,
      child: ListTile(
        leading: Icon(icon, color: Colors.teal),
        title: Text(title),
        trailing: Switch(value: value, onChanged: onChanged),
      ),
    );
  }
}

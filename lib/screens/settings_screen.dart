import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartaquaapp/screens/do_chart_screen.dart';
import 'package:smartaquaapp/screens/wifi_config_screen.dart';
import 'species_selection_screen.dart';
import 'alerts_screen.dart';
import 'alert_history_screen.dart';

import '../providers/species_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/history_provider.dart';
import '../providers/alerts_provider.dart';
import '../providers/active_pond_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);
    final selectedSpecies = ref.watch(selectedSpeciesProvider);
    final activePond = ref.watch(activePondProvider);

    const userName = "Shreyas";
    const userEmail = "shreyas@apple.com";
    const deviceId = "ESP32-AQ1234";

    final isTestPond = activePond != 'pond-A';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          // if (isTestPond)
          //   Padding(
          //     padding: const EdgeInsets.only(right: 12),
          //     child: Chip(
          //       label: const Text(
          //         'TEST MODE',
          //         style: TextStyle(color: Colors.white),
          //       ),
          //       backgroundColor: Colors.orange,
          //     ),
          //   )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ================= PROFILE =================
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundImage:
                    AssetImage('assets/profile_placeholder.png'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    userEmail,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ================= DEVICE =================
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: Icon(
                  connectivity ? Icons.cloud_done : Icons.cloud_off,
                  color: connectivity ? Colors.green : Colors.red,
                ),
                title: Text('Connected Device: $deviceId'),
                subtitle: Text(connectivity ? 'Online' : 'Offline'),
              ),
            ),

            const SizedBox(height: 28),

            // ================= POND CONFIG =================
            const Text(
              'Pond Configuration',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            Card(
              elevation: 2,
              child: ListTile(
                leading: Icon(
                  Icons.water,
                  color: isTestPond ? Colors.orange : Colors.teal,
                ),
                title: const Text('Active Pond'),
                subtitle: Text(
                  activePond == 'pond-B'
                      ? 'Production Pond (Live)'
                      : 'Test Pond (Safe)',
                ),
                trailing: const Icon(Icons.swap_horiz),
                onTap: () => _showPondSelector(context, ref),
              ),
            ),

            const SizedBox(height: 30),

            // ================= SPECIES =================
            const Text(
              'Farmed Species',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),

            if (selectedSpecies.isEmpty)
              const Text(
                'No species selected yet.',
                style: TextStyle(color: Colors.grey),
              )
            else
              Column(
                children: selectedSpecies.map((s) {
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(
                        s.category == SpeciesCategory.fish
                            ? Icons.set_meal
                            : Icons.water,
                        color: Colors.teal,
                      ),
                      title: Text(s.label),
                      subtitle: Text(
                        'Category: ${s.category.label} | DO ≥ ${s.doThreshold} mg/L',
                      ),
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 30),

            // ================= NAVIGATION =================
            const Text(
              'Data & Monitoring',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),

            _navTile(
              context,
              icon: Icons.show_chart,
              title: 'Sensor Trends',
              subtitle: 'pH & Turbidity graphs',
              screen: const SensorTrendsScreen(),
            ),
            _navTile(
              context,
              icon: Icons.notifications_active,
              title: 'Active Alerts',
              subtitle: 'Current unresolved alerts',
              screen: const AlertsScreen(),
            ),
            _navTile(
              context,
              icon: Icons.history,
              title: 'Alert History',
              subtitle: 'All past alerts',
              screen: const AlertHistoryScreen(),
            ),
            _navTile(
              context,
              icon: Icons.science,
              title: 'Select Species',
              subtitle: 'Configure farm species',
              screen: const SpeciesSelectionScreen(),
            ),
            _navTile(
              context,
              icon: Icons.wifi,
              title: 'Configure Wi-Fi',
              subtitle: 'Send network credentials to ESP',
              screen: const WifiConfigScreen(),
            ),

            const SizedBox(height: 20),

            // ================= UTILITIES =================
            const Text(
              'Utilities',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Clear Local Sensor Data'),
                subtitle: const Text('History & cached readings'),
                onTap: () {
                  ref.read(historyProvider.notifier).clear();
                  ref.read(alertsProvider.notifier).clear();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Local data cleared')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= POND SELECTOR =================

  void _showPondSelector(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pondTile(ref, 'pond-B', 'Production Pond'),
          _pondTile(ref, 'pond-test', 'Test Pond'),
          _pondTile(ref, 'pond-lab', 'Simulation Pond'),
        ],
      ),
    );
  }

  Widget _pondTile(WidgetRef ref, String id, String label) {
    return ListTile(
      leading: const Icon(Icons.water),
      title: Text(label),
      subtitle: Text(id),
      onTap: () {
        ref.read(activePondProvider.notifier).state = id;
        Navigator.pop(ref.context);
      },
    );
  }

  // ================= NAV TILE =================

  Widget _navTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required Widget screen,
      }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.teal),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          );
        },
      ),
    );
  }
}

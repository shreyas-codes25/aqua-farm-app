import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';

import '../providers/cloud_latest_provider.dart';
import '../providers/alerts_provider.dart';
import '../models/alert_item.dart';
import 'alerts_screen.dart';
import 'control_panel_screen.dart';
import 'settings_screen.dart';
import 'do_chart_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  // ================= ALERT NOTIFICATION =================
  Future<void> _showSystemNotification(int count) async {
    const androidDetails = AndroidNotificationDetails(
      'alerts_channel_id',
      'Alerts',
      importance: Importance.max,
      priority: Priority.high,
    );

    await FlutterLocalNotificationsPlugin().show(
      0,
      'Smart Aqua Alert',
      'You have $count unacknowledged alerts!',
      const NotificationDetails(android: androidDetails),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(alertsProvider);
    final latest = ref.watch(cloudLatestProvider);

    final pages = [
      _dashboard(context, latest),
      const ControlPanelScreen(),
      const AlertsScreen(),
      const SensorTrendsScreen(),
      const SettingsScreen(),
    ];

    return SafeArea(
      child: Scaffold(
        body: pages[_selectedIndex],
        bottomNavigationBar: _bottomBar(alerts),
      ),
    );
  }

  // ================= BOTTOM BAR =================
  Widget _bottomBar(List<AlertItem> alerts) {
    final unack = alerts.where((a) => !a.acknowledged).length;

    return StylishBottomBar(
      option: BubbleBarOptions(barStyle: BubbleBarStyle.vertical),
      currentIndex: _selectedIndex,
      onTap: (i) => setState(() => _selectedIndex = i),
      items: [
        _item(Icons.dashboard, 'Dashboard'),
        _item(Icons.control_camera, 'Control'),
        _item(Icons.notifications, 'Alerts', badge: unack),
        _item(Icons.bar_chart, 'Charts'),
        _item(Icons.settings, 'Settings'),
      ],
    );
  }

  BottomBarItem _item(IconData icon, String label, {int badge = 0}) {
    return BottomBarItem(
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon),
          if (badge > 0)
            Positioned(
              right: -6,
              top: -2,
              child: CircleAvatar(
                radius: 9,
                backgroundColor: Colors.red,
                child: Text(
                  '$badge',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            )
        ],
      ),
      selectedIcon: Icon(icon),
      title: Text(label),
      selectedColor: Colors.teal,
    );
  }

  // ================= DASHBOARD =================
  Widget _dashboard(BuildContext context, AsyncValue latest) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Aqua Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active),
            onPressed: () async {
              ref.read(alertsProvider.notifier).addDummyAlerts(2);
              final count = ref
                  .read(alertsProvider)
                  .where((a) => !a.acknowledged)
                  .length;
              await _showSystemNotification(count);
            },
          )
        ],
      ),
      body: latest.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (reading) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _sensorCard(
                title: 'pH Level',
                value: reading.ph.toStringAsFixed(2),
                unit: '',
                icon: Icons.science,
                color: Colors.blue,
              ),
              _sensorCard(
                title: 'Turbidity',
                value: reading.turbidity.toStringAsFixed(2),
                unit: 'NTU',
                icon: Icons.opacity,
                color: Colors.brown,
              ),
              _sensorCard(
                title: 'Temperature',
                value: reading.temperature.toStringAsFixed(1),
                unit: '°C',
                icon: Icons.thermostat,
                color: Colors.orange,
              ),

              const SizedBox(height: 20),

              _summarySection(reading),

              const SizedBox(height: 12),
              Text(
                'Last updated: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(reading.time.toLocal())}',
                style: const TextStyle(color: Colors.grey),
              ),

            ],
          ),
        ),
      ),
    );
  }

  // ================= SENSOR CARD =================
  Widget _sensorCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '$value $unit',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ================= SUMMARY =================
  Widget _summarySection(reading) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _summaryChip(
                    'pH', reading.ph.toStringAsFixed(2), Colors.blue),
                _summaryChip(
                    'Turbidity',
                    '${reading.turbidity.toStringAsFixed(1)} NTU',
                    Colors.brown),
                _summaryChip(
                    'Temp',
                    '${reading.temperature.toStringAsFixed(1)} °C',
                    Colors.orange),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _summaryChip(String label, String value, Color color) {
    return Chip(
      avatar: CircleAvatar(
        backgroundColor: color.withOpacity(0.2),
        child: Icon(Icons.circle, size: 12, color: color),
      ),
      label: Text(
        '$label: $value',
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      backgroundColor: Colors.grey.shade100,
    );
  }
}

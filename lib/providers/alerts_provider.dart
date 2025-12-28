import 'package:flutter_riverpod/legacy.dart';
import '../models/alert_item.dart';

final alertsProvider =
StateNotifierProvider<AlertsNotifier, List<AlertItem>>(
      (ref) => AlertsNotifier(),
);

class AlertsNotifier extends StateNotifier<List<AlertItem>> {
  AlertsNotifier() : super([]);

  /// ➕ Add single alert
  void add(AlertItem alert) {
    state = [alert, ...state];
  }

  /// ✅ Acknowledge alert
  void acknowledge(String id) {
    state = [
      for (final a in state)
        if (a.id == id)
          AlertItem(
            id: a.id,
            type: a.type,
            time: a.time,
            actionTaken: a.actionTaken,
            acknowledged: true,
          )
        else
          a,
    ];
  }

  /// 🧹 Clear all alerts
  void clear() => state = [];

  /// 🧪 DEMO / TESTING: Add dummy alerts
  void addDummyAlerts(int count) {
    final now = DateTime.now();

    final dummyAlerts = List.generate(count, (i) {
      return AlertItem(
        id: '${now.millisecondsSinceEpoch}-$i',
        type: 'Demo Alert ${i + 1}',
        time: now.subtract(Duration(minutes: i * 2)),
        actionTaken: 'No action taken',
        acknowledged: false,
      );
    });

    state = [...dummyAlerts, ...state];
  }
}

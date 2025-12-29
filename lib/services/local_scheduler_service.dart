import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/schedule_model.dart';
import 'cloud_command_service.dart';


class LocalSchedulerService {
  static Timer? _timer;

  static Future<void> start() async {
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
      _checkSchedules();
    });
  }

  static Future<void> _checkSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    final weekdayIndex = now.weekday - 1; // Mon = 0
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    // -------- FEED --------
    final feedRaw = prefs.getString('feed_schedule');
    if (feedRaw != null) {
      final feed = FeedSchedule.fromJson(jsonDecode(feedRaw));

      if (feed.days[weekdayIndex] && feed.times.contains(hhmm)) {
        await CloudCommandService.sendCommand('feed');
      }
    }

    // -------- PUMP --------
    final pumpRaw = prefs.getString('pump_schedule');
    if (pumpRaw != null) {
      final pump = PumpSchedule.fromJson(jsonDecode(pumpRaw));

      if (!pump.days[weekdayIndex]) return;

      if (hhmm == pump.onTime) {
        await CloudCommandService.sendCommand('pump');
      }

      if (hhmm == pump.offTime) {
        await CloudCommandService.sendCommand('pump');
      }
    }
  }

  static Future<void> saveFeedSchedule(FeedSchedule schedule) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('feed_schedule', jsonEncode(schedule.toJson()));
  }

  static Future<void> savePumpSchedule(PumpSchedule schedule) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('pump_schedule', jsonEncode(schedule.toJson()));
  }
}

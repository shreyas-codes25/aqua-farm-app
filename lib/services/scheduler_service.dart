import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_command_service.dart';

class SchedulerService {
  SchedulerService._();
  static final SchedulerService instance = SchedulerService._();

  Timer? _timer;

  // ---------- STORED DATA ----------
  List<bool> feedDays = List.filled(7, false);
  List<String> feedTimes = [];

  List<bool> pumpDays = List.filled(7, false);
  String? pumpOn;
  String? pumpOff;

  // ---------- INIT ----------
  Future<void> init() async {
    await _load();
    _startTimer();
  }

  // ---------- TIMER ----------
  void _startTimer() {
    _timer ??= Timer.periodic(
      const Duration(seconds: 30),
          (_) => _checkSchedules(),
    );
  }

  // ---------- CHECK ----------
  void _checkSchedules() {
    final now = TimeOfDay.now();
    final today = DateTime.now().weekday - 1; // Mon = 0

    final nowStr = _fmt(now);

    // ---- FEED ----
    if (feedDays[today]) {
      for (final t in feedTimes) {
        if (t == nowStr) {
          CloudCommandService.sendCommand('feed');
        }
      }
    }

    // ---- PUMP ----
    if (pumpDays[today]) {
      if (pumpOn == nowStr || pumpOff == nowStr) {
        CloudCommandService.sendCommand('pump');
      }
    }
  }

  // ---------- SAVE ----------
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList('feedTimes', feedTimes);
    await prefs.setStringList(
        'feedDays', feedDays.map((e) => e ? '1' : '0').toList());

    await prefs.setStringList(
        'pumpDays', pumpDays.map((e) => e ? '1' : '0').toList());
    if (pumpOn != null) await prefs.setString('pumpOn', pumpOn!);
    if (pumpOff != null) await prefs.setString('pumpOff', pumpOff!);
  }

  // ---------- LOAD ----------
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();

    feedTimes = prefs.getStringList('feedTimes') ?? [];

    final fd = prefs.getStringList('feedDays');
    if (fd != null) {
      feedDays = fd.map((e) => e == '1').toList();
    }

    final pd = prefs.getStringList('pumpDays');
    if (pd != null) {
      pumpDays = pd.map((e) => e == '1').toList();
    }

    pumpOn = prefs.getString('pumpOn');
    pumpOff = prefs.getString('pumpOff');
  }

  // ---------- HELPERS ----------
  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

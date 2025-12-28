import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:intl/intl.dart';

import '../providers/chart_provider.dart';
import '../providers/history_provider.dart';
import '../models/sensor_reading.dart';
import '../utils/avg_enum.dart';

/// Which sensor to plot
enum ChartType { ph, turbidity }

class SensorTrendsScreen extends ConsumerWidget {
  const SensorTrendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readings = ref.watch(historyProvider);
    final avgMode = ref.watch(avgModeProvider);
    final chartType = ref.watch(chartTypeProvider);

    final processed = _applyAveraging(readings, avgMode);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sensor Trends'),
        actions: [
          // 📊 Sensor selector
          DropdownButtonHideUnderline(
            child: DropdownButton<ChartType>(
              value: chartType,
              icon: const Icon(Icons.water_drop, color: Colors.white),
              dropdownColor: Colors.white,
              items: const [
                DropdownMenuItem(
                  value: ChartType.ph,
                  child: Text('pH'),
                ),
                DropdownMenuItem(
                  value: ChartType.turbidity,
                  child: Text('Turbidity'),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  ref.read(chartTypeProvider.notifier).state = v;
                }
              },
            ),
          ),
          const SizedBox(width: 12),

          // 📈 Averaging selector
          DropdownButtonHideUnderline(
            child: DropdownButton<AvgMode>(
              value: avgMode,
              icon: const Icon(Icons.show_chart, color: Colors.white),
              dropdownColor: Colors.white,
              items: AvgMode.values.map((m) {
                return DropdownMenuItem(
                  value: m,
                  child: Text(avgModeLabel(m)),
                );
              }).toList(),
              onChanged: (m) {
                if (m != null) {
                  ref.read(avgModeProvider.notifier).state = m;
                }
              },
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: processed.isEmpty
          ? const Center(child: Text('No data yet'))
          : Padding(
        padding: const EdgeInsets.all(16),
        child: _buildChart(processed, chartType),
      ),
    );
  }

  // ===================== CHART =====================

  Widget _buildChart(List<SensorReading> data, ChartType type) {
    final spots = <FlSpot>[];

    final startTime = data.first.time.millisecondsSinceEpoch.toDouble();

    for (final r in data) {
      final x =
          (r.time.millisecondsSinceEpoch.toDouble() - startTime) / 1000.0;

      final y = type == ChartType.ph ? r.ph : r.turbidity;

      spots.add(FlSpot(x, y));
    }

    // --- Dynamic Y-axis scaling ---
    final yValues = spots.map((e) => e.y).toList();

    double dataMin = yValues.reduce((a, b) => a < b ? a : b);
    double dataMax = yValues.reduce((a, b) => a > b ? a : b);

    final padding = type == ChartType.ph ? 0.2 : 0.5;

    final minY = (dataMin - padding).clamp(0, double.infinity).toDouble();
    final maxY = dataMax + padding;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          horizontalInterval: type == ChartType.ph ? 0.2 : 0.5,
        ),
        borderData: FlBorderData(show: true),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 10,
              getTitlesWidget: (value, _) {
                final time =
                DateTime.fromMillisecondsSinceEpoch(
                    startTime.toInt() + (value * 1000).toInt());
                return Text(
                  DateFormat('HH:mm:ss').format(time),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true),
          ),
          rightTitles:
          AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
          AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            barWidth: 3,
            dotData: FlDotData(show: false),
            color: Colors.teal,
            belowBarData: BarAreaData(
              show: true,
              color: Colors.teal.withOpacity(0.15),
            ),
          ),
        ],
      ),
    );
  }


  // ===================== AVERAGING =====================

  List<SensorReading> _applyAveraging(
      List<SensorReading> data,
      AvgMode mode,
      ) {
    if (mode == AvgMode.raw) return data;

    final window = mode == AvgMode.avg10
        ? 10
        : mode == AvgMode.avg20
        ? 20
        : 30;

    final result = <SensorReading>[];

    for (int i = 0; i < data.length; i++) {
      final start = max(0, i - window + 1);
      final slice = data.sublist(start, i + 1);

      final avgPh = (slice
          .map((e) => e.ph)
          .reduce((a, b) => a + b) /
          slice.length)
          .toDouble();

      final avgTurb = (slice
          .map((e) => e.turbidity)
          .reduce((a, b) => a + b) /
          slice.length)
          .toDouble();


      result.add(
        SensorReading(
          ph: avgPh,
          turbidity: avgTurb,
          time: data[i].time,
          temperature: 23,
          doLevel: 2
        ),
      );
    }

    return result;
  }
}

// ===================== PROVIDERS =====================

final chartTypeProvider =
StateProvider<ChartType>((ref) => ChartType.ph);

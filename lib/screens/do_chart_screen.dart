import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:intl/intl.dart';

import '../providers/api_history_provider.dart';
import '../providers/chart_provider.dart';
import '../models/sensor_reading.dart';
import '../utils/avg_enum.dart';

/// Which sensor to plot
enum ChartType { ph, turbidity, temperature }

class SensorTrendsScreen extends ConsumerWidget {
  const SensorTrendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readingsAsync = ref.watch(apiHistoryProvider);
    final avgMode = ref.watch(avgModeProvider);
    final chartType = ref.watch(chartTypeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sensor Trends'),
        actions: [
          // 📊 Sensor selector
          DropdownButtonHideUnderline(
            child: DropdownButton<ChartType>(
              value: chartType,
              icon: const Icon(Icons.show_chart, color: Colors.white),
              dropdownColor: Colors.white,
              items: const [
                DropdownMenuItem(value: ChartType.ph, child: Text('pH')),
                DropdownMenuItem(
                    value: ChartType.turbidity,
                    child: Text('Turbidity')),
                DropdownMenuItem(
                    value: ChartType.temperature,
                    child: Text('Temperature')),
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
              icon: const Icon(Icons.timeline, color: Colors.white),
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
      body: readingsAsync.when(
        loading: () =>
        const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (readings) {
          if (readings.isEmpty) {
            return const Center(child: Text('No data yet'));
          }

          final processed = _applyAveraging(readings, avgMode);

          return Padding(
            padding: const EdgeInsets.all(16),
            child: _buildChart(processed, chartType),
          );
        },
      ),
    );
  }

  // ===================== CHART =====================

  Widget _buildChart(List<SensorReading> data, ChartType type) {
    final spots = <FlSpot>[];
    final startTime =
    data.first.time.millisecondsSinceEpoch.toDouble();

    for (final r in data) {
      final x =
          (r.time.millisecondsSinceEpoch.toDouble() - startTime) /
              1000.0;

      final y = switch (type) {
        ChartType.ph => r.ph,
        ChartType.turbidity => r.turbidity,
        ChartType.temperature => r.temperature,
      };

      spots.add(FlSpot(x, y));
    }

    final yValues = spots.map((e) => e.y).toList();
    final dataMin = yValues.reduce(min);
    final dataMax = yValues.reduce(max);

    final padding = chartPadding(type);
    final minY =
    (dataMin - padding).clamp(0, double.infinity).toDouble();
    final maxY = dataMax + padding;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          chartLabel(type),
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                horizontalInterval: chartGridInterval(type),
              ),
              borderData: FlBorderData(show: true),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    getTitlesWidget: (value, _) => Text(
                      value.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 10,
                    getTitlesWidget: (value, _) {
                      final time =
                      DateTime.fromMillisecondsSinceEpoch(
                        startTime.toInt() +
                            (value * 1000).toInt(),
                      );
                      return Text(
                        DateFormat('HH:mm:ss').format(time),
                        style:
                        const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                rightTitles: AxisTitles(
                    sideTitles:
                    SideTitles(showTitles: false)),
                topTitles: AxisTitles(
                    sideTitles:
                    SideTitles(showTitles: false)),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  barWidth: 3,
                  color: chartColor(type),
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color:
                    chartColor(type).withOpacity(0.15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ===================== AVERAGING =====================

  List<SensorReading> _applyAveraging(
      List<SensorReading> data,
      AvgMode mode,
      ) {
    if (mode == AvgMode.raw) return data;

    final window = switch (mode) {
      AvgMode.avg10 => 10,
      AvgMode.avg20 => 20,
      AvgMode.avg30 => 30,
      _ => 10,
    };

    final result = <SensorReading>[];

    for (int i = 0; i < data.length; i++) {
      final start = max(0, i - window + 1);
      final slice = data.sublist(start, i + 1);

      final avgPh =
          slice.map((e) => e.ph).reduce((a, b) => a + b) /
              slice.length;

      final avgTurb =
          slice
              .map((e) => e.turbidity)
              .reduce((a, b) => a + b) /
              slice.length;

      final avgTemp =
          slice
              .map((e) => e.temperature)
              .reduce((a, b) => a + b) /
              slice.length;

      result.add(
        SensorReading(
          ph: avgPh,
          turbidity: avgTurb,
          temperature: avgTemp,
          time: data[i].time,
          restock: data[i].restock,
          doLevel: data[i].doLevel,
        ),
      );
    }

    return result;
  }
}

// ===================== HELPERS =====================

String chartLabel(ChartType type) {
  switch (type) {
    case ChartType.ph:
      return 'pH Level';
    case ChartType.turbidity:
      return 'Turbidity (NTU)';
    case ChartType.temperature:
      return 'Temperature (°C)';
  }
}

Color chartColor(ChartType type) {
  switch (type) {
    case ChartType.ph:
      return Colors.blue;
    case ChartType.turbidity:
      return Colors.brown;
    case ChartType.temperature:
      return Colors.deepOrange;
  }
}

double chartPadding(ChartType type) {
  switch (type) {
    case ChartType.ph:
      return 0.2;
    case ChartType.turbidity:
      return 0.5;
    case ChartType.temperature:
      return 1.0;
  }
}

double chartGridInterval(ChartType type) {
  switch (type) {
    case ChartType.ph:
      return 0.2;
    case ChartType.turbidity:
      return 0.5;
    case ChartType.temperature:
      return 1.0;
  }
}

// ===================== PROVIDERS =====================

final chartTypeProvider =
StateProvider<ChartType>((ref) => ChartType.ph);

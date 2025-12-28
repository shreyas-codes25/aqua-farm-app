import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../utils/avg_enum.dart';

enum ChartType { ph, turbidity }

final avgModeProvider =
StateProvider<AvgMode>((ref) => AvgMode.raw);

final chartTypeProvider =
StateProvider<ChartType>((ref) => ChartType.ph);

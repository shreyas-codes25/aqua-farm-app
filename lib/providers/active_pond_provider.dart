// providers/active_pond_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final activePondProvider = StateProvider<String>((ref) {
  return 'pond-B'; // default = REAL pond
});

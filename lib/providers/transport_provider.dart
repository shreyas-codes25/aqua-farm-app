import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

enum TransportMode {
  auto,
  wifiOnly,
}

final transportModeProvider =
StateProvider<TransportMode>((ref) => TransportMode.auto);

class SensorReading {
  final DateTime time;
  final double temperature;
  final double ph;
  final double doLevel;
  final double turbidity;


  SensorReading({
    required this.time,
    required this.temperature,
    required this.ph,
    required this.doLevel,
    required this.turbidity,
  });
  factory SensorReading.fromApi(Map<String, dynamic> json) {
    return SensorReading(
      temperature: (json['temperature'] ?? 0).toDouble(),
      turbidity: (json['turbidity'] ?? 0).toDouble(),
      ph: (json['ph'] ?? 0).toDouble(),
      doLevel: (json['do'] ?? 0).toDouble(), // if present
      time: DateTime.parse(json['timestamp']),
    );
  }


}


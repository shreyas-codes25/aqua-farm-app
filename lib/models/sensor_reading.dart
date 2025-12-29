class SensorReading {
  final DateTime time;
  final double temperature;
  final double ph;
  final double doLevel;
  final double turbidity;
  final bool restock;

  SensorReading({
    required this.time,
    required this.temperature,
    required this.ph,
    required this.doLevel,
    required this.turbidity,
    required this.restock,
  });

  factory SensorReading.fromApi(Map<String, dynamic> json) {
    return SensorReading(
      temperature: (json['temperature'] ?? 0).toDouble(),
      turbidity: (json['turbidity'] ?? 0).toDouble(),
      ph: (json['ph'] ?? 0).toDouble(),
      doLevel: (json['do'] ?? 0).toDouble(),

      // 🔴 IMPORTANT FIX: convert UTC → local time
      time: DateTime.parse(json['timestamp']).toLocal(),

      // 🔔 NEW FIELD
      restock: json['restock'] == true,
    );
  }
  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      temperature: (json['temperature'] ?? 0).toDouble(),
      turbidity: (json['turbidity'] ?? 0).toDouble(),
      ph: (json['ph'] ?? 0).toDouble(),
      doLevel: (json['do'] ?? 0).toDouble(),
      restock: json['restock'] == true,

      // ✅ FIXED TIMEZONE ISSUE
      time: DateTime.parse(json['timestamp']).toLocal(),
    );
  }
}

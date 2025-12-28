class AlertItem {
  final String id;
  final String type;
  final DateTime time;
  final String actionTaken;
  bool acknowledged;

  AlertItem({
    required this.id,
    required this.type,
    required this.time,
    required this.actionTaken,
    this.acknowledged = false,
  });

  /// ✅ API → Model
  factory AlertItem.fromApi(Map<String, dynamic> json) {
    return AlertItem(
      id: json['id']?.toString() ?? '',
      type: json['type'] ?? 'unknown',
      actionTaken: json['actionTaken'] ?? 'None',
      acknowledged: json['acknowledged'] ?? false,
      time: DateTime.parse(json['timestamp']),
    );
  }
}

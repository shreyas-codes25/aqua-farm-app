class FeedSchedule {
  final List<bool> days; // Mon–Sun
  final List<String> times; // ["08:00", "14:00"]

  FeedSchedule({required this.days, required this.times});

  Map<String, dynamic> toJson() => {
    'days': days,
    'times': times,
  };

  factory FeedSchedule.fromJson(Map<String, dynamic> json) {
    return FeedSchedule(
      days: List<bool>.from(json['days']),
      times: List<String>.from(json['times']),
    );
  }
}

class PumpSchedule {
  final List<bool> days;
  final String onTime;
  final String offTime;

  PumpSchedule({
    required this.days,
    required this.onTime,
    required this.offTime,
  });

  Map<String, dynamic> toJson() => {
    'days': days,
    'onTime': onTime,
    'offTime': offTime,
  };

  factory PumpSchedule.fromJson(Map<String, dynamic> json) {
    return PumpSchedule(
      days: List<bool>.from(json['days']),
      onTime: json['onTime'],
      offTime: json['offTime'],
    );
  }
}

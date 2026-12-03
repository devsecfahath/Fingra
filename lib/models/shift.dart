class Shift {
  final String date; // YYYY-MM-DD
  final String startTime; // HH:mm e.g. "08:30"
  final String endTime; // HH:mm e.g. "17:30"
  final bool isCrossMidnight; // true for night shifts (e.g. 22:00 to 06:00 next day)
  final bool isOffDay; // true if holiday or day off

  Shift({
    required this.date,
    required this.startTime,
    required this.endTime,
    this.isCrossMidnight = false,
    this.isOffDay = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'start_time': startTime,
      'end_time': endTime,
      'is_cross_midnight': isCrossMidnight ? 1 : 0,
      'is_off_day': isOffDay ? 1 : 0,
    };
  }

  factory Shift.fromMap(Map<String, dynamic> map) {
    return Shift(
      date: map['date'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      isCrossMidnight: (map['is_cross_midnight'] as int? ?? 0) == 1,
      isOffDay: (map['is_off_day'] as int? ?? 0) == 1,
    );
  }

  Shift copyWith({
    String? date,
    String? startTime,
    String? endTime,
    bool? isCrossMidnight,
    bool? isOffDay,
  }) {
    return Shift(
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isCrossMidnight: isCrossMidnight ?? this.isCrossMidnight,
      isOffDay: isOffDay ?? this.isOffDay,
    );
  }
}


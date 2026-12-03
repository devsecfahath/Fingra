enum AttendanceStatus {
  pending, // 0 - Not yet confirmed
  onTime,  // 1 - Confirmed on time
  late,    // 2 - Confirmed after scheduled time + 10 mins
  missed,  // 3 - Day ended without confirmation
}

class AttendanceRecord {
  final String date; // YYYY-MM-DD
  final String? inConfirmedAt; // HH:mm:ss
  final String? outConfirmedAt; // HH:mm:ss
  final AttendanceStatus inStatus;
  final AttendanceStatus outStatus;
  final bool inReminderSent;
  final bool outReminderSent;

  AttendanceRecord({
    required this.date,
    this.inConfirmedAt,
    this.outConfirmedAt,
    this.inStatus = AttendanceStatus.pending,
    this.outStatus = AttendanceStatus.pending,
    this.inReminderSent = false,
    this.outReminderSent = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'in_confirmed_at': inConfirmedAt,
      'out_confirmed_at': outConfirmedAt,
      'in_status': inStatus.index,
      'out_status': outStatus.index,
      'in_reminder_sent': inReminderSent ? 1 : 0,
      'out_reminder_sent': outReminderSent ? 1 : 0,
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      date: map['date'] as String,
      inConfirmedAt: map['in_confirmed_at'] as String?,
      outConfirmedAt: map['out_confirmed_at'] as String?,
      inStatus: AttendanceStatus.values[(map['in_status'] as int? ?? 0).clamp(0, 3)],
      outStatus: AttendanceStatus.values[(map['out_status'] as int? ?? 0).clamp(0, 3)],
      inReminderSent: (map['in_reminder_sent'] as int? ?? 0) == 1,
      outReminderSent: (map['out_reminder_sent'] as int? ?? 0) == 1,
    );
  }

  AttendanceRecord copyWith({
    String? date,
    String? inConfirmedAt,
    String? outConfirmedAt,
    AttendanceStatus? inStatus,
    AttendanceStatus? outStatus,
    bool? inReminderSent,
    bool? outReminderSent,
  }) {
    return AttendanceRecord(
      date: date ?? this.date,
      inConfirmedAt: inConfirmedAt ?? this.inConfirmedAt,
      outConfirmedAt: outConfirmedAt ?? this.outConfirmedAt,
      inStatus: inStatus ?? this.inStatus,
      outStatus: outStatus ?? this.outStatus,
      inReminderSent: inReminderSent ?? this.inReminderSent,
      outReminderSent: outReminderSent ?? this.outReminderSent,
    );
  }
}


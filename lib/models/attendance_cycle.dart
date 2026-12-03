import 'package:intl/intl.dart';

class AttendanceCycle {
  final int cycleYear;  // e.g. 2026
  final int cycleMonth; // e.g. 11 (November cycle: Oct 26 to Nov 25)

  AttendanceCycle(this.cycleYear, this.cycleMonth);

  DateTime get startDate {
    // 26th of previous month
    return DateTime(cycleYear, cycleMonth - 1, 26);
  }

  DateTime get endDate {
    // 25th of cycle month
    return DateTime(cycleYear, cycleMonth, 25);
  }

  String get startDateStr {
    return "${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}";
  }

  String get endDateStr {
    return "${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}";
  }

  String get title {
    final startFormat = DateFormat('MMM d');
    final endFormat = DateFormat('MMM d, yyyy');
    return "${startFormat.format(startDate).toUpperCase()} — ${endFormat.format(endDate).toUpperCase()}";
  }

  AttendanceCycle previous() {
    final prevMonthDate = DateTime(cycleYear, cycleMonth - 1, 1);
    return AttendanceCycle(prevMonthDate.year, prevMonthDate.month);
  }

  AttendanceCycle next() {
    final nextMonthDate = DateTime(cycleYear, cycleMonth + 1, 1);
    return AttendanceCycle(nextMonthDate.year, nextMonthDate.month);
  }

  static AttendanceCycle forDate(DateTime date) {
    // If date is on or after 26th, it belongs to the following month's cycle
    // e.g. Nov 26 belongs to December cycle (Nov 26 to Dec 25)
    // e.g. Nov 4 belongs to November cycle (Oct 26 to Nov 25)
    if (date.day >= 26) {
      final next = DateTime(date.year, date.month + 1, 1);
      return AttendanceCycle(next.year, next.month);
    } else {
      return AttendanceCycle(date.year, date.month);
    }
  }

  List<DateTime> getAllDays() {
    final days = <DateTime>[];
    DateTime current = startDate;
    while (!current.isAfter(endDate)) {
      days.add(current);
      current = current.add(const Duration(days: 1));
    }
    return days;
  }
}

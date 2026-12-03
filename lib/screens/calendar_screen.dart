import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/shift.dart';
import '../models/attendance_record.dart';
import '../models/attendance_cycle.dart';
import '../services/database_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late AttendanceCycle _currentCycle;
  Map<String, Shift> _shifts = {};
  Map<String, AttendanceRecord> _records = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _currentCycle = AttendanceCycle.forDate(DateTime.now());
    _loadCycleData();
  }

  Future<void> _loadCycleData() async {
    setState(() => _isLoading = true);

    final shifts = await DatabaseService.instance.getShiftsForRange(
      _currentCycle.startDateStr,
      _currentCycle.endDateStr,
    );
    final records = await DatabaseService.instance.getAttendanceForRange(
      _currentCycle.startDateStr,
      _currentCycle.endDateStr,
    );

    setState(() {
      _shifts = shifts;
      _records = records;
      _isLoading = false;
    });
  }

  void _previousCycle() {
    setState(() {
      _currentCycle = _currentCycle.previous();
    });
    _loadCycleData();
  }

  void _nextCycle() {
    setState(() {
      _currentCycle = _currentCycle.next();
    });
    _loadCycleData();
  }

  void _showDayDetails(DateTime date) async {
    final dateStr =
        "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    final shift = await DatabaseService.instance.getOrCreateShiftForDate(dateStr);
    final record = await DatabaseService.instance.getOrCreateAttendance(dateStr);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF18181B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: Color(0xFF27272A)),
      ),
      builder: (context) {
        final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(date);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        color: Color(0xFFFAFAFA),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF71717A), size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Shift Details
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF27272A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        shift.isOffDay ? Icons.beach_access : Icons.schedule,
                        size: 16,
                        color: const Color(0xFFA1A1AA),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        shift.isOffDay
                            ? "Scheduled: Day Off / Holiday"
                            : "Scheduled: ${shift.startTime} — ${shift.endTime}${shift.isCrossMidnight ? ' (+1 Night)' : ''}",
                        style: const TextStyle(
                          color: Color(0xFFE4E4E7),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Morning Details
                _buildInspectionRow(
                  label: "Morning In",
                  time: record.inConfirmedAt,
                  status: record.inStatus,
                  isOff: shift.isOffDay,
                ),

                const Divider(color: Color(0xFF27272A), height: 20),

                // Evening Details
                _buildInspectionRow(
                  label: "Evening Out",
                  time: record.outConfirmedAt,
                  status: record.outStatus,
                  isOff: shift.isOffDay,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInspectionRow({
    required String label,
    required String? time,
    required AttendanceStatus status,
    required bool isOff,
  }) {
    String statusLabel;
    Color statusColor;

    if (isOff) {
      statusLabel = "Not Applicable (Off Day)";
      statusColor = const Color(0xFF71717A);
    } else if (time != null) {
      if (status == AttendanceStatus.onTime) {
        statusLabel = "✅ Confirmed at $time (On Time)";
        statusColor = const Color(0xFF10B981);
      } else {
        statusLabel = "⚠️ Confirmed at $time (Late)";
        statusColor = const Color(0xFFF59E0B);
      }
    } else {
      statusLabel = "❌ Missed / Pending";
      statusColor = const Color(0xFFEF4444);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFA1A1AA),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          statusLabel,
          style: TextStyle(
            color: statusColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final allDays = _currentCycle.getAllDays();

    // Calculate cycle statistics
    int scheduledDays = 0;
    int confirmedBothDays = 0;
    int missedDays = 0;
    final now = DateTime.now();

    for (final date in allDays) {
      final dateStr =
          "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      final shift = _shifts[dateStr];
      final record = _records[dateStr];

      if (shift != null && !shift.isOffDay) {
        scheduledDays++;
        final isPast = date.isBefore(DateTime(now.year, now.month, now.day));

        final inDone = record?.inConfirmedAt != null;
        final outDone = record?.outConfirmedAt != null;

        if (inDone && outDone) {
          confirmedBothDays++;
        } else if (isPast) {
          missedDays++;
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF09090B),
        elevation: 0,
        title: const Text(
          "ATTENDANCE LEDGER",
          style: TextStyle(
            color: Color(0xFFEDEDED),
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            children: [
              // Cycle Switcher Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Color(0xFFEDEDED)),
                    onPressed: _previousCycle,
                  ),
                  Text(
                    _currentCycle.title,
                    style: const TextStyle(
                      color: Color(0xFFFAFAFA),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontFamily: 'monospace',
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, color: Color(0xFFEDEDED)),
                    onPressed: _nextCycle,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Cycle Stats Summary
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF18181B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF27272A)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCol("Scheduled", "$scheduledDays", const Color(0xFFE4E4E7)),
                    _buildStatCol("Confirmed", "$confirmedBothDays", const Color(0xFF10B981)),
                    _buildStatCol("Missed", "$missedDays", const Color(0xFFEF4444)),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Cycle Days Grid
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFF10B981)))
                    : _buildCycleGrid(allDays),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFFA1A1AA),
            fontSize: 10,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildCycleGrid(List<DateTime> allDays) {
    final now = DateTime.now();

    return GridView.builder(
      itemCount: allDays.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5, // 5 per row for clean calendar day view
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
      ),
      itemBuilder: (context, index) {
        final date = allDays[index];
        final dateStr =
            "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

        final shift = _shifts[dateStr];
        final record = _records[dateStr];

        final isToday = date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;

        final dayFormatted = DateFormat('d MMM').format(date);
        final dayOfWeek = DateFormat('EEE').format(date);

        return InkWell(
          onTap: () => _showDayDetails(date),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              color: isToday
                  ? const Color(0xFF27272A)
                  : const Color(0xFF18181B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isToday
                    ? const Color(0xFF10B981)
                    : const Color(0xFF27272A),
                width: isToday ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  dayFormatted,
                  style: TextStyle(
                    color: isToday
                        ? const Color(0xFF10B981)
                        : const Color(0xFFE4E4E7),
                    fontSize: 11,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
                    fontFamily: 'monospace',
                  ),
                ),
                Text(
                  dayOfWeek,
                  style: TextStyle(
                    color: isToday
                        ? const Color(0xFF34D399)
                        : const Color(0xFF71717A),
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 6),
                _buildStatusDot(date, shift, record),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusDot(
      DateTime date, Shift? shift, AttendanceRecord? record) {
    if (shift == null || shift.isOffDay) {
      return Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: Color(0xFF52525B), // Dim gray for day off
          shape: BoxShape.circle,
        ),
      );
    }

    final inDone = record?.inConfirmedAt != null;
    final outDone = record?.outConfirmedAt != null;

    final now = DateTime.now();
    final isPast = date.isBefore(DateTime(now.year, now.month, now.day));

    Color dotColor;
    if (inDone && outDone) {
      dotColor = const Color(0xFF10B981); // Emerald: Both complete
    } else if (inDone || outDone) {
      dotColor = const Color(0xFFF59E0B); // Amber: Half complete
    } else if (isPast) {
      dotColor = const Color(0xFFEF4444); // Red: Missed
    } else {
      dotColor = const Color(0xFF3F3F46); // Pending future
    }

    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: dotColor,
        shape: BoxShape.circle,
      ),
    );
  }
}

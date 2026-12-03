import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/shift.dart';
import '../models/attendance_record.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../widgets/fingerprint_button.dart';

class ScannerScreen extends StatefulWidget {
  final VoidCallback onNavigateToCalendar;
  final VoidCallback onNavigateToSchedule;

  const ScannerScreen({
    super.key,
    required this.onNavigateToCalendar,
    required this.onNavigateToSchedule,
  });

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isLoading = true;
  late String _todayDateStr;
  Shift? _todayShift;
  AttendanceRecord? _todayRecord;

  // Selected event: true = Morning In, false = Evening Out
  bool _isMorningSelected = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayDateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final shift = await DatabaseService.instance.getOrCreateShiftForDate(_todayDateStr);
    final record = await DatabaseService.instance.getOrCreateAttendance(_todayDateStr);

    // Schedule 10-minute reminders if not already scheduled
    if (!shift.isOffDay) {
      await NotificationService.instance.scheduleShiftReminders(shift);
    }

    // Auto-select evening if morning is already done
    if (record.inConfirmedAt != null && record.outConfirmedAt == null) {
      _isMorningSelected = false;
    }

    setState(() {
      _todayShift = shift;
      _todayRecord = record;
      _isLoading = false;
    });
  }

  Future<void> _onFingerprintCompleted() async {
    if (_todayRecord == null || _todayShift == null) return;

    final now = DateTime.now();
    final timeStr = DateFormat('HH:mm:ss').format(now);
    final timeFormatted = DateFormat('hh:mm a').format(now);

    if (_isMorningSelected) {
      // Calculate on-time vs late
      final startParts = _todayShift!.startTime.split(':');
      final startHour = int.tryParse(startParts[0]) ?? 8;
      final startMin = int.tryParse(startParts[1]) ?? 30;
      final shiftStartDateTime = DateTime(now.year, now.month, now.day, startHour, startMin + 10);

      final status = now.isBefore(shiftStartDateTime)
          ? AttendanceStatus.onTime
          : AttendanceStatus.late;

      final updatedRecord = _todayRecord!.copyWith(
        inConfirmedAt: timeStr,
        inStatus: status,
      );

      await DatabaseService.instance.saveAttendance(updatedRecord);
      await NotificationService.instance.cancelInReminder(_todayDateStr);

      setState(() {
        _todayRecord = updatedRecord;
      });

      if (mounted) {
        _showConfirmationBanner("Morning In Confirmed at $timeFormatted");
      }
    } else {
      // Evening Out confirmation
      final endParts = _todayShift!.endTime.split(':');
      final endHour = int.tryParse(endParts[0]) ?? 17;
      final endMin = int.tryParse(endParts[1]) ?? 30;

      final outDate = _todayShift!.isCrossMidnight
          ? DateTime(now.year, now.month, now.day + 1)
          : DateTime(now.year, now.month, now.day);

      final shiftEndDateTime = DateTime(outDate.year, outDate.month, outDate.day, endHour, endMin + 10);

      final status = now.isBefore(shiftEndDateTime)
          ? AttendanceStatus.onTime
          : AttendanceStatus.late;

      final updatedRecord = _todayRecord!.copyWith(
        outConfirmedAt: timeStr,
        outStatus: status,
      );

      await DatabaseService.instance.saveAttendance(updatedRecord);
      await NotificationService.instance.cancelOutReminder(_todayDateStr);

      setState(() {
        _todayRecord = updatedRecord;
      });

      if (mounted) {
        _showConfirmationBanner("Evening Out Confirmed at $timeFormatted");
      }
    }
  }

  void _showConfirmationBanner(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Color(0xFFF4F4F5),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF18181B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0xFF10B981), width: 1),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF09090B),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF10B981)),
        ),
      );
    }

    final isMorningDone = _todayRecord?.inConfirmedAt != null;
    final isEveningDone = _todayRecord?.outConfirmedAt != null;

    final isCurrentSelectedDone =
        _isMorningSelected ? isMorningDone : isEveningDone;

    final currentCompletionTime = _isMorningSelected
        ? (_todayRecord?.inConfirmedAt ?? '')
        : (_todayRecord?.outConfirmedAt ?? '');

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF09090B),
        elevation: 0,
        title: const Text(
          "FINGERPRINT COMPANION",
          style: TextStyle(
            color: Color(0xFFEDEDED),
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, color: Color(0xFFA1A1AA)),
            tooltip: "Calendar History",
            onPressed: widget.onNavigateToCalendar,
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, color: Color(0xFFA1A1AA)),
            tooltip: "Shift Settings",
            onPressed: widget.onNavigateToSchedule,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date & Shift Badge
              _buildHeaderCard(),

              const SizedBox(height: 24),

              // Morning In / Evening Out Toggle
              _buildShiftSelector(isMorningDone, isEveningDone),

              const Spacer(),

              // 5-Second Hold Fingerprint Hero Widget
              FingerprintButton(
                isCompleted: isCurrentSelectedDone,
                completionTimeText: currentCompletionTime,
                onHoldCompleted: _onFingerprintCompleted,
              ),

              const Spacer(),

              // Today's Status Ledger
              _buildStatusLedger(isMorningDone, isEveningDone),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d').format(now);

    String shiftLabel;
    if (_todayShift!.isOffDay) {
      shiftLabel = "DAY OFF / HOLIDAY";
    } else if (_todayShift!.isCrossMidnight) {
      shiftLabel = "${_todayShift!.startTime} — ${_todayShift!.endTime} (+1 Night Shift)";
    } else {
      shiftLabel = "${_todayShift!.startTime} — ${_todayShift!.endTime}";
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF27272A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formattedDate.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFFA1A1AA),
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                _todayShift!.isOffDay
                    ? Icons.beach_access_rounded
                    : _todayShift!.isCrossMidnight
                        ? Icons.bedtime_outlined
                        : Icons.schedule_rounded,
                size: 16,
                color: _todayShift!.isOffDay
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF10B981),
              ),
              const SizedBox(height: 0, width: 8),
              Text(
                shiftLabel,
                style: const TextStyle(
                  color: Color(0xFFFAFAFA),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShiftSelector(bool isMorningDone, bool isEveningDone) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF27272A)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              title: "Morning In",
              isSelected: _isMorningSelected,
              isDone: isMorningDone,
              onTap: () {
                setState(() => _isMorningSelected = true);
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildTabButton(
              title: "Evening Out",
              isSelected: !_isMorningSelected,
              isDone: isEveningDone,
              onTap: () {
                setState(() => _isMorningSelected = false);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required bool isSelected,
    required bool isDone,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF27272A) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                color: isSelected ? const Color(0xFFFAFAFA) : const Color(0xFFA1A1AA),
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            if (isDone) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: Color(0xFF10B981),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusLedger(bool isMorningDone, bool isEveningDone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF27272A)),
      ),
      child: Column(
        children: [
          _buildLedgerRow(
            label: "Morning In",
            time: _todayRecord?.inConfirmedAt,
            status: _todayRecord?.inStatus ?? AttendanceStatus.pending,
          ),
          const Divider(color: Color(0xFF27272A), height: 16),
          _buildLedgerRow(
            label: "Evening Out",
            time: _todayRecord?.outConfirmedAt,
            status: _todayRecord?.outStatus ?? AttendanceStatus.pending,
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerRow({
    required String label,
    required String? time,
    required AttendanceStatus status,
  }) {
    String statusText;
    Color statusColor;

    if (time != null) {
      if (status == AttendanceStatus.onTime) {
        statusText = "$time  (ON TIME)";
        statusColor = const Color(0xFF10B981);
      } else {
        statusText = "$time  (LATE)";
        statusColor = const Color(0xFFF59E0B);
      }
    } else {
      statusText = "Pending";
      statusColor = const Color(0xFF71717A);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFD4D4D8),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          statusText,
          style: TextStyle(
            color: statusColor,
            fontSize: 12,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/shift.dart';
import '../models/attendance_cycle.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late AttendanceCycle _currentCycle;
  Map<String, Shift> _shifts = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _currentCycle = AttendanceCycle.forDate(DateTime.now());
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    setState(() => _isLoading = true);

    final shifts = await DatabaseService.instance.getShiftsForRange(
      _currentCycle.startDateStr,
      _currentCycle.endDateStr,
    );

    // Fill missing days with default
    final allDays = _currentCycle.getAllDays();
    for (final day in allDays) {
      final dateStr =
          "${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}";
      if (!shifts.containsKey(dateStr)) {
        final shift =
            await DatabaseService.instance.getOrCreateShiftForDate(dateStr);
        shifts[dateStr] = shift;
      }
    }

    setState(() {
      _shifts = shifts;
      _isLoading = false;
    });
  }

  void _previousCycle() {
    setState(() {
      _currentCycle = _currentCycle.previous();
    });
    _loadShifts();
  }

  void _nextCycle() {
    setState(() {
      _currentCycle = _currentCycle.next();
    });
    _loadShifts();
  }

  void _openBulkShiftSetter() {
    String startTime = "22:00";
    String endTime = "06:00";
    bool isCrossMidnight = true;
    bool includeSaturdays = false;
    bool includeSundays = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF18181B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: Color(0xFF27272A)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "SET ENTIRE CYCLE SHIFT",
                            style: TextStyle(
                              color: Color(0xFFFAFAFA),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: Color(0xFF71717A), size: 20),
                            onPressed: () => Navigator.pop(modalCtx),
                          ),
                        ],
                      ),
                      Text(
                        _currentCycle.title,
                        style: const TextStyle(
                          color: Color(0xFF10B981),
                          fontSize: 12,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "QUICK PRESETS",
                        style: TextStyle(
                          color: Color(0xFFA1A1AA),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: (!isCrossMidnight && startTime == "08:30")
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF27272A),
                                ),
                                backgroundColor:
                                    (!isCrossMidnight && startTime == "08:30")
                                        ? const Color(0xFF27272A)
                                        : Colors.transparent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                setModalState(() {
                                  startTime = "08:30";
                                  endTime = "17:30";
                                  isCrossMidnight = false;
                                });
                              },
                              child: const Column(
                                children: [
                                  Text("☀️ DAY SHIFT",
                                      style: TextStyle(
                                          color: Color(0xFFFAFAFA),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  SizedBox(height: 2),
                                  Text("08:30 — 17:30",
                                      style: TextStyle(
                                          color: Color(0xFFA1A1AA),
                                          fontSize: 11,
                                          fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: (isCrossMidnight && startTime == "22:00")
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF27272A),
                                ),
                                backgroundColor:
                                    (isCrossMidnight && startTime == "22:00")
                                        ? const Color(0xFF27272A)
                                        : Colors.transparent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                setModalState(() {
                                  startTime = "22:00";
                                  endTime = "06:00";
                                  isCrossMidnight = true;
                                });
                              },
                              child: const Column(
                                children: [
                                  Text("🌙 NIGHT SHIFT",
                                      style: TextStyle(
                                          color: Color(0xFF38BDF8),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  SizedBox(height: 2),
                                  Text("22:00 — 06:00 (+1)",
                                      style: TextStyle(
                                          color: Color(0xFFA1A1AA),
                                          fontSize: 11,
                                          fontFamily: 'monospace')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFF27272A)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTimePickerTile(
                              label: "Start",
                              timeStr: startTime,
                              onTimePicked: (newTime) {
                                setModalState(() {
                                  startTime = newTime;
                                  if (_isCrossMidnight(startTime, endTime)) {
                                    isCrossMidnight = true;
                                  }
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTimePickerTile(
                              label: "End",
                              timeStr: endTime,
                              onTimePicked: (newTime) {
                                setModalState(() {
                                  endTime = newTime;
                                  if (_isCrossMidnight(startTime, endTime)) {
                                    isCrossMidnight = true;
                                  }
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          "Night Shift (+1 Day)",
                          style:
                              TextStyle(color: Color(0xFFE4E4E7), fontSize: 13),
                        ),
                        subtitle: const Text(
                          "End time is on the next calendar day",
                          style:
                              TextStyle(color: Color(0xFF71717A), fontSize: 11),
                        ),
                        value: isCrossMidnight,
                        activeThumbColor: const Color(0xFF38BDF8),
                        onChanged: (val) =>
                            setModalState(() => isCrossMidnight = val),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Include Saturdays as working days",
                            style: TextStyle(
                                color: Color(0xFFD4D4D8), fontSize: 13)),
                        value: includeSaturdays,
                        activeColor: const Color(0xFF10B981),
                        onChanged: (val) => setModalState(
                            () => includeSaturdays = val ?? false),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Include Sundays as working days",
                            style: TextStyle(
                                color: Color(0xFFD4D4D8), fontSize: 13)),
                        value: includeSundays,
                        activeColor: const Color(0xFF10B981),
                        onChanged: (val) =>
                            setModalState(() => includeSundays = val ?? false),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () async {
                          await DatabaseService.instance.bulkSetCycleShifts(
                            startDate: _currentCycle.startDate,
                            endDate: _currentCycle.endDate,
                            startTime: startTime,
                            endTime: endTime,
                            isCrossMidnight: isCrossMidnight,
                            includeSaturdays: includeSaturdays,
                            includeSundays: includeSundays,
                          );

                          final updatedShifts = await DatabaseService.instance
                              .getShiftsForRange(_currentCycle.startDateStr,
                                  _currentCycle.endDateStr);
                          for (final s in updatedShifts.values) {
                            if (!s.isOffDay) {
                              await NotificationService.instance
                                  .scheduleShiftReminders(s);
                            }
                          }

                          if (!mounted) return;
                          Navigator.of(context).pop();
                          _loadShifts();
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Cycle updated to ${isCrossMidnight ? 'Night Shift' : 'Day Shift'}!",
                                  style:
                                      const TextStyle(color: Color(0xFFFAFAFA)),
                                ),
                                backgroundColor: const Color(0xFF18181B),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: const BorderSide(
                                      color: Color(0xFF10B981)),
                                ),
                              ),
                            );
                        },
                        child: const Text(
                          "APPLY TO ENTIRE CYCLE (26th — 25th)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _editSingleDay(String dateStr) async {
    final currentShift =
        await DatabaseService.instance.getOrCreateShiftForDate(dateStr);

    String startTime = currentShift.startTime;
    String endTime = currentShift.endTime;
    bool isCrossMidnight = currentShift.isCrossMidnight;
    bool isOffDay = currentShift.isOffDay;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (builderCtx, setDialogState) {
            final parsedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
            final formattedDate = DateFormat('EEEE, MMM d').format(parsedDate);

            return AlertDialog(
              backgroundColor: const Color(0xFF18181B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFF27272A)),
              ),
              title: Text(
                formattedDate,
                style: const TextStyle(
                  color: Color(0xFFEDEDED),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "Day Off / Holiday",
                        style:
                            TextStyle(color: Color(0xFFE4E4E7), fontSize: 14),
                      ),
                      value: isOffDay,
                      activeThumbColor: const Color(0xFF10B981),
                      onChanged: (val) => setDialogState(() => isOffDay = val),
                    ),
                    if (!isOffDay) ...[
                      const Divider(color: Color(0xFF27272A)),
                      const SizedBox(height: 8),
                      _buildTimePickerTile(
                        label: "Shift Start",
                        timeStr: startTime,
                        onTimePicked: (newTime) {
                          setDialogState(() {
                            startTime = newTime;
                            if (_isCrossMidnight(startTime, endTime)) {
                              isCrossMidnight = true;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildTimePickerTile(
                        label: "Shift End",
                        timeStr: endTime,
                        onTimePicked: (newTime) {
                          setDialogState(() {
                            endTime = newTime;
                            if (_isCrossMidnight(startTime, endTime)) {
                              isCrossMidnight = true;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          "Night Shift (+1 Day)",
                          style:
                              TextStyle(color: Color(0xFFE4E4E7), fontSize: 14),
                        ),
                        value: isCrossMidnight,
                        activeThumbColor: const Color(0xFF38BDF8),
                        onChanged: (val) =>
                            setDialogState(() => isCrossMidnight = val),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text("CANCEL",
                      style: TextStyle(color: Color(0xFF71717A))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: () async {
                    final updatedShift = currentShift.copyWith(
                      startTime: startTime,
                      endTime: endTime,
                      isCrossMidnight: isCrossMidnight,
                      isOffDay: isOffDay,
                    );

                    await DatabaseService.instance.saveShift(updatedShift);
                    await NotificationService.instance
                        .scheduleShiftReminders(updatedShift);

                    if (!mounted) return;
                    Navigator.of(context).pop();
                    _loadShifts();
                  },
                  child: const Text("SAVE",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool _isCrossMidnight(String start, String end) {
    try {
      final s = int.parse(start.replaceAll(':', ''));
      final e = int.parse(end.replaceAll(':', ''));
      return s > e;
    } catch (_) {
      return false;
    }
  }

  Widget _buildTimePickerTile({
    required String label,
    required String timeStr,
    required ValueChanged<String> onTimePicked,
  }) {
    return InkWell(
      onTap: () async {
        final parts = timeStr.split(':');
        final initialTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 8,
          minute: int.tryParse(parts[1]) ?? 30,
        );

        final picked = await showTimePicker(
          context: context,
          initialTime: initialTime,
          builder: (pickerCtx, child) {
            return Theme(
              data: ThemeData.dark().copyWith(
                colorScheme: const ColorScheme.dark(
                  primary: Color(0xFF10B981),
                  surface: Color(0xFF18181B),
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null) {
          final h = picked.hour.toString().padLeft(2, '0');
          final m = picked.minute.toString().padLeft(2, '0');
          onTimePicked("$h:$m");
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF27272A),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    const TextStyle(color: Color(0xFFD4D4D8), fontSize: 13)),
            Text(
              timeStr,
              style: const TextStyle(
                color: Color(0xFF10B981),
                fontSize: 14,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allDays = _currentCycle.getAllDays();

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF09090B),
        elevation: 0,
        title: const Text(
          "SHIFT MANAGER",
          style: TextStyle(
            color: Color(0xFFEDEDED),
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        color: Color(0xFFEDEDED)),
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
                    icon: const Icon(Icons.chevron_right,
                        color: Color(0xFFEDEDED)),
                    onPressed: _nextCycle,
                  ),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF27272A),
                    foregroundColor: const Color(0xFF10B981),
                    side: const BorderSide(color: Color(0xFF10B981), width: 1),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.auto_mode_rounded, size: 18),
                  label: const Text(
                    "⚡ SET ENTIRE CYCLE (NIGHT / DAY)",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  onPressed: _openBulkShiftSetter,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF10B981)))
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: allDays.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final date = allDays[index];
                        final dateStr =
                            "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

                        final shift = _shifts[dateStr];
                        final dayFormatted = DateFormat('d MMM').format(date);
                        final dayOfWeek = DateFormat('EEE').format(date);

                        String timingText;
                        Color statusColor;

                        if (shift == null || shift.isOffDay) {
                          timingText = "DAY OFF / HOLIDAY";
                          statusColor = const Color(0xFF71717A);
                        } else if (shift.isCrossMidnight) {
                          timingText =
                              "${shift.startTime} — ${shift.endTime} (+1 Night)";
                          statusColor = const Color(0xFF38BDF8);
                        } else {
                          timingText = "${shift.startTime} — ${shift.endTime}";
                          statusColor = const Color(0xFF10B981);
                        }

                        return InkWell(
                          onTap: () => _editSingleDay(dateStr),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF18181B),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF27272A)),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 75,
                                  child: Text(
                                    "$dayFormatted $dayOfWeek",
                                    style: const TextStyle(
                                      color: Color(0xFFFAFAFA),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    timingText,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 13,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: Color(0xFF52525B),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

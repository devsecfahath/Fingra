import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/shift.dart';
import '../models/attendance_record.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._internal();
  static Database? _database;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'attendance_companion.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE shifts (
            date TEXT PRIMARY KEY,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            is_cross_midnight INTEGER NOT NULL DEFAULT 0,
            is_off_day INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE attendance_logs (
            date TEXT PRIMARY KEY,
            in_confirmed_at TEXT,
            out_confirmed_at TEXT,
            in_status INTEGER NOT NULL DEFAULT 0,
            out_status INTEGER NOT NULL DEFAULT 0,
            in_reminder_sent INTEGER NOT NULL DEFAULT 0,
            out_reminder_sent INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

  // --- Shifts ---

  Future<Shift> getOrCreateShiftForDate(String date) async {
    final db = await database;
    final results = await db.query(
      'shifts',
      where: 'date = ?',
      whereArgs: [date],
    );

    if (results.isNotEmpty) {
      return Shift.fromMap(results.first);
    }

    // Default shift: Mon-Fri 08:30 to 17:30, Sat-Sun Off
    final parsedDate = DateTime.tryParse(date) ?? DateTime.now();
    final isWeekend = parsedDate.weekday == DateTime.saturday ||
        parsedDate.weekday == DateTime.sunday;

    final defaultShift = Shift(
      date: date,
      startTime: '08:30',
      endTime: '17:30',
      isCrossMidnight: false,
      isOffDay: isWeekend,
    );

    await saveShift(defaultShift);
    return defaultShift;
  }

  Future<void> saveShift(Shift shift) async {
    final db = await database;
    await db.insert(
      'shifts',
      shift.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Shift>> getShiftsForRange(
      String startDate, String endDate) async {
    final db = await database;
    final results = await db.query(
      'shifts',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC',
    );

    final map = <String, Shift>{};
    for (final row in results) {
      final shift = Shift.fromMap(row);
      map[shift.date] = shift;
    }
    return map;
  }

  Future<void> bulkSetCycleShifts({
    required DateTime startDate,
    required DateTime endDate,
    required String startTime,
    required String endTime,
    required bool isCrossMidnight,
    required bool includeSaturdays,
    required bool includeSundays,
  }) async {
    final db = await database;
    final batch = db.batch();

    DateTime current = startDate;
    while (!current.isAfter(endDate)) {
      final dateStr =
          "${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}";
      final isSat = current.weekday == DateTime.saturday;
      final isSun = current.weekday == DateTime.sunday;

      bool isOff = false;
      if (isSun && !includeSundays) isOff = true;
      if (isSat && !includeSaturdays) isOff = true;

      final shift = Shift(
        date: dateStr,
        startTime: startTime,
        endTime: endTime,
        isCrossMidnight: isCrossMidnight,
        isOffDay: isOff,
      );

      batch.insert('shifts', shift.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      current = current.add(const Duration(days: 1));
    }

    await batch.commit(noResult: true);
  }

  // --- Attendance Records ---

  Future<AttendanceRecord> getOrCreateAttendance(String date) async {
    final db = await database;
    final results = await db.query(
      'attendance_logs',
      where: 'date = ?',
      whereArgs: [date],
    );

    if (results.isNotEmpty) {
      return AttendanceRecord.fromMap(results.first);
    }

    final newRecord = AttendanceRecord(date: date);
    await db.insert('attendance_logs', newRecord.toMap());
    return newRecord;
  }

  Future<void> saveAttendance(AttendanceRecord record) async {
    final db = await database;
    await db.insert(
      'attendance_logs',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, AttendanceRecord>> getAttendanceForRange(
      String startDate, String endDate) async {
    final db = await database;
    final results = await db.query(
      'attendance_logs',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC',
    );

    final map = <String, AttendanceRecord>{};
    for (final row in results) {
      final record = AttendanceRecord.fromMap(row);
      map[record.date] = record;
    }
    return map;
  }
}

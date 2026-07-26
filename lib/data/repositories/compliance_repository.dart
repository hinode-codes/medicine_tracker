import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';
import 'package:milya_medicine_tracker/domain/models/dose_log.dart';
import 'package:sqflite/sqflite.dart';

class ComplianceRepository {
  final Database db;

  ComplianceRepository(this.db);

  /// Logs or updates the compliance status of a specific dose slot
  Future<void> logDoseStatus({
    required int medicationId,
    required DateTime scheduledTime,
    required DoseStatus status,
    String? notes,
  }) async {
    final scheduledIso = scheduledTime.toIso8601String();
    final nowIso = DateTime.now().toIso8601String();

    final existing = await db.query(
      'dose_logs',
      where: 'medication_id = ? AND scheduled_time = ?',
      whereArgs: [medicationId, scheduledIso],
    );

    if (existing.isNotEmpty) {
      final logId = existing.first['id'] as int;

      await db.update(
        'dose_logs',
        {
          'status': status.value,
          'action_timestamp': nowIso,
          'notes': notes,
        },
        where: 'id = ?',
        whereArgs: [logId],
      );
    } else {
      final log = DoseLog(
        medicationId: medicationId,
        scheduledTime: scheduledTime,
        status: status,
        actionTimestamp: DateTime.now(),
        notes: notes,
      );

      await db.insert('dose_logs', log.toMap());
    }
  }

  Future<void> logAlarmAction({
    required int medicationId,
    required DateTime scheduledTime,
    required AlarmAction action,
    String? notes,
  }) async {
    final DoseStatus? status = switch (action) {
      AlarmAction.taken => DoseStatus.taken,
      AlarmAction.skipped => DoseStatus.skipped,
      AlarmAction.snoozed => null,
    };

    if (status != null) {
      await logDoseStatus(
        medicationId: medicationId,
        scheduledTime: scheduledTime,
        status: status,
        notes: notes,
      );
    }
  }

  Future<List<DoseLog>> getLogsForMedication(int medicationId) async {
    final List<Map<String, dynamic>> results = await db.query(
      'dose_logs',
      where: 'medication_id = ?',
      whereArgs: [medicationId],
      orderBy: 'scheduled_time DESC',
    );

    return results.map((map) => DoseLog.fromMap(map)).toList();
  }

  Future<List<DoseLog>> getLogsForDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final List<Map<String, dynamic>> results = await db.query(
      'dose_logs',
      where: 'scheduled_time BETWEEN ? AND ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'scheduled_time ASC',
    );

    return results.map((map) => DoseLog.fromMap(map)).toList();
  }
}
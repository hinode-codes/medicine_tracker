import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:milya_medicine_tracker/core/database/database_service.dart';
import 'package:milya_medicine_tracker/core/platform/alarm_service_factory.dart';
import 'package:milya_medicine_tracker/data/repositories/compliance_repository.dart';
import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';
import 'package:milya_medicine_tracker/domain/models/dose_log.dart';
import 'package:milya_medicine_tracker/domain/models/dose_slot_item.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final databaseProvider = FutureProvider<Database>((ref) async {
  return await DatabaseService().database;
});

final alarmServiceProvider = Provider<AlarmService>((ref) {
  final service = AlarmServiceFactory.create();
  service.initialize();
  return service;
});

final complianceRepositoryProvider =
    Provider.family<ComplianceRepository, Database>((ref, db) {
  return ComplianceRepository(db);
});

final settingsProvider = FutureProvider<Map<String, String>>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final List<Map<String, dynamic>> rows = await db.query('settings');

  return {
    for (final row in rows) row['key'] as String: row['value'] as String,
  };
});

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final dailyTimelineProvider = FutureProvider<List<DoseSlot>>((ref) async {
  final date = ref.watch(selectedDateProvider);
  final db = await ref.watch(databaseProvider.future);

  final startOfDay = DateTime(date.year, date.month, date.day, 0, 0, 0);
  final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  final List<Map<String, dynamic>> medRows = await db.query(
    'medications',
    where: 'is_active = 1',
  );
  final medications = medRows.map((map) => Medication.fromMap(map)).toList();

  final List<Map<String, dynamic>> logRows = await db.query(
    'dose_logs',
    where: 'scheduled_time BETWEEN ? AND ?',
    whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
  );
  final logs = logRows.map((map) => DoseLog.fromMap(map)).toList();

  final Map<String, DoseLog> logMap = {
    for (final log in logs)
      '${log.medicationId}_${log.scheduledTime.toIso8601String()}': log,
  };

  final Map<DateTime, List<DoseSlotItem>> slotMap = {};

  for (final med in medications) {
    if (med.id == null) continue;

    final endTime = med.startTime.add(Duration(days: med.durationDays));
    DateTime currentSlot = med.startTime;

    while (currentSlot.isBefore(endTime)) {
      if (!currentSlot.isBefore(startOfDay) && !currentSlot.isAfter(endOfDay)) {
        final lookupKey = '${med.id}_${currentSlot.toIso8601String()}';
        final matchedLog = logMap[lookupKey];

        final item = DoseSlotItem(
          medication: med,
          status: matchedLog?.status ?? DoseStatus.pending,
          logId: matchedLog?.id,
        );

        slotMap.putIfAbsent(currentSlot, () => []).add(item);
      }

      currentSlot = currentSlot.add(Duration(hours: med.intervalHours));
    }
  }

  final sortedTimes = slotMap.keys.toList()..sort();

  return sortedTimes
      .map((time) => DoseSlot(
            scheduledTime: time,
            items: slotMap[time]!,
          ))
      .toList();
});
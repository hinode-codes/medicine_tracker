import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';
import 'package:sqflite/sqflite.dart';

class NextDoseScheduler {
  final Database db;
  final AlarmService alarmService;

  NextDoseScheduler({required this.db, required this.alarmService});

  static int getSlotAlarmId(DateTime time) {
    return (time.millisecondsSinceEpoch ~/ 60000) & 0x7FFFFFFF;
  }

  static DateTime? calculateNextDoseTime(
    Medication med, {
    DateTime? relativeTo,
  }) {
    final now = relativeTo ?? DateTime.now();
    final endTime = med.startTime.add(Duration(days: med.durationDays));

    if (now.isAfter(endTime)) {
      return null;
    }

    DateTime currentSlot = med.startTime;

    while (currentSlot.isBefore(endTime)) {
      if (currentSlot.isAfter(now)) {
        return currentSlot;
      }

      currentSlot = currentSlot.add(Duration(hours: med.intervalHours));
    }

    return null;
  }

  /// Helper to retrieve configured alarm sound path from settings table
  Future<String> _getAudioPath() async {
    final settingsRows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['alarm_sound_path'],
    );

    return settingsRows.isNotEmpty
        ? settingsRows.first['value'] as String
        : 'assets/audio/default_alarm.mp3';
  }

  /// Evaluates priority & grouping when a new medication is added:
  /// - Same time slot: Groups with the existing slot alarm.
  /// - Earlier time slot: Cancels existing further-out alarm & schedules this one.
  /// - Later time slot: Does nothing (scheduled when earlier slot finishes).
  Future<void> onMedicationAdded(Medication newMed) async {
    if (!newMed.isActive || newMed.id == null) {
      return;
    }

    final newNextTime = calculateNextDoseTime(newMed);

    if (newNextTime == null) {
      return;
    }

    final List<Map<String, dynamic>> rows = await db.query(
      'medications',
      where: 'is_active = 1 AND id != ?',
      whereArgs: [newMed.id],
    );

    final List<Medication> existingMeds =
        rows.map((r) => Medication.fromMap(r)).toList();

    DateTime? existingEarliestTime;

    for (final med in existingMeds) {
      final nextTime = calculateNextDoseTime(med);

      if (nextTime != null) {
        if (existingEarliestTime == null ||
            nextTime.isBefore(existingEarliestTime)) {
          existingEarliestTime = nextTime;
        }
      }
    }

    // If the new medication's slot is after the current scheduled slot, do nothing
    if (existingEarliestTime != null &&
        newNextTime.isAfter(existingEarliestTime)) {
      return;
    }

    // If the new medication is earlier than the currently scheduled slot, cancel the old one
    if (existingEarliestTime != null &&
        newNextTime.isBefore(existingEarliestTime)) {
      await alarmService.cancelAlarm(getSlotAlarmId(existingEarliestTime));
    }

    // Gather all active medications sharing this newNextTime slot
    final allActiveMeds = [...existingMeds, newMed];
    final slotMedications = allActiveMeds.where((med) {
      final t = calculateNextDoseTime(med);

      return t != null && t.isAtSameMomentAs(newNextTime);
    }).toList();

    final medicationNames = slotMedications.map((m) => m.name).toList();
    final audioPath = await _getAudioPath();

    await alarmService.scheduleDoseAlarm(
      alarmId: getSlotAlarmId(newNextTime),
      scheduledTime: newNextTime,
      audioPath: audioPath,
      medicationNames: medicationNames,
    );
  }

  /// Scans for past dose slots that were missed/dismissed while the app was closed,
/// logs them as `skipped`, and schedules the next upcoming alarm.
Future<void> catchUpMissedDoses() async {
  final now = DateTime.now();

  final List<Map<String, dynamic>> rows = await db.query(
    'medications',
    where: 'is_active = 1',
  );

  final activeMeds = rows.map((r) => Medication.fromMap(r)).toList();

  for (final med in activeMeds) {
    if (med.id == null) {
      continue;
    }

    final endTime = med.startTime.add(Duration(days: med.durationDays));
    DateTime slotTime = med.startTime;

    while (slotTime.isBefore(now) && slotTime.isBefore(endTime)) {
      // Format ISO string or timestamp depending on your DB schema
      final String timeIso = slotTime.toIso8601String();

      // Check if this specific dose slot already has a compliance log entry
      final existingLogs = await db.query(
        'compliance_logs', // Replace with your actual compliance table name
        where: 'medication_id = ? AND scheduled_time = ?',
        whereArgs: [med.id, timeIso],
      );

      // If no log exists, the alarm rang in the past but wasn't handled -> log as skipped
      if (existingLogs.isEmpty) {
        await db.insert('compliance_logs', {
          'medication_id': med.id,
          'scheduled_time': timeIso,
          'action': 'skipped', // or AlarmAction.skipped.name
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      slotTime = slotTime.add(Duration(hours: med.intervalHours));
    }
  }

  // Now that all past missed slots are logged, schedule the next upcoming future alarm
  await scheduleNextForGroup(activeMeds);
}

  /// Calculates and schedules only the next upcoming dose time slot
  /// for a list of medications (e.g., after a group alarm is cleared).
  Future<void> scheduleNextForGroup(List<Medication> medications) async {
    final Map<DateTime, List<Medication>> upcomingSlots = {};

    for (final med in medications) {
      if (med.id == null || !med.isActive) {
        continue;
      }

      final nextTime = calculateNextDoseTime(med);

      if (nextTime != null) {
        upcomingSlots.putIfAbsent(nextTime, () => []).add(med);
      }
    }

    if (upcomingSlots.isEmpty) {
      return;
    }
    
    // Find the earliest upcoming slot
    final earliestSlotTime =
        upcomingSlots.keys.reduce((a, b) => a.isBefore(b) ? a : b);
    final slotMedications = upcomingSlots[earliestSlotTime]!;
    final medicationNames = slotMedications.map((m) => m.name).toList();
    final audioPath = await _getAudioPath();

    await alarmService.scheduleDoseAlarm(
      alarmId: getSlotAlarmId(earliestSlotTime),
      scheduledTime: earliestSlotTime,
      audioPath: audioPath,
      medicationNames: medicationNames,
    );
  }
}
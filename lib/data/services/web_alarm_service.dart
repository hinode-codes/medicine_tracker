import 'dart:async';

import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';

class WebAlarmService implements AlarmService {
  final Map<int, Timer> _activeTimers = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleDoseAlarm({
    required int alarmId,
    required DateTime scheduledTime,
    required String audioPath,
    String title = 'Medication Reminder',
    String? body,
    List<String>? medicationNames,
  }) async {
    _activeTimers[alarmId]?.cancel();

    final duration = scheduledTime.difference(DateTime.now());
    if (duration.isNegative) return;

    _activeTimers[alarmId] = Timer(duration, () {
      // Trigger in-app dialog or web notification
    });
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    _activeTimers[alarmId]?.cancel();
    _activeTimers.remove(alarmId);
  }
}

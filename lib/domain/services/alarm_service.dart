abstract class AlarmService {
  Future<void> initialize();

  Future<void> scheduleDoseAlarm({
    required int alarmId,
    required DateTime scheduledTime,
    required String audioPath,
    String title = 'Medication Reminder',
    String? body,
    List<String>? medicationNames,
  });

  Future<void> cancelAlarm(int alarmId);
}
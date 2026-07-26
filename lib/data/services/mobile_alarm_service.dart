import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:milya_medicine_tracker/data/services/permission_service.dart';
import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';

class MobileAlarmService implements AlarmService {
  final PermissionService _permissionService = PermissionService();

  @override
  Future<void> initialize() async {
    await Alarm.init();

    final hasPermissions = await _permissionService.hasAlarmPermissions();

    if (!hasPermissions) {
      await _permissionService.requestAlarmPermissions();
    }
  }

  @override
  Future<void> scheduleDoseAlarm({
    required int alarmId,
    required DateTime scheduledTime,
    required String audioPath,
    String title = 'Medication Reminder',
    String? body,
    List<String>? medicationNames,
  }) async {
    final String? resolvedAsset = audioPath.isNotEmpty ? audioPath : null;

    final String resolvedBody = () {
      if (medicationNames != null && medicationNames.isNotEmpty) {
        if (medicationNames.length == 1) {
          return 'Time to take ${medicationNames.first}.';
        }
        return 'Time to take: ${medicationNames.join(', ')}.';
      }
      
      return body ?? 'It is time to take your scheduled medication.';
    }();

    final alarmSettings = AlarmSettings(
      id: alarmId,
      dateTime: scheduledTime,
      assetAudioPath: resolvedAsset,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.8,
        fadeDuration: const Duration(seconds: 3),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: title,
        body: resolvedBody,
        stopButton: 'Dismiss',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    await Alarm.stop(alarmId);
  }
}
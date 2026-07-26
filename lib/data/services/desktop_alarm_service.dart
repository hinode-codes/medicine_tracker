import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';

class DesktopAlarmService implements AlarmService {
  AudioPlayer? _audioPlayer;
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final Map<int, Timer> _scheduledTimers = {};
  Process? _activeAudioProcess;

  @override
  Future<void> initialize() async {
    if (!Platform.isLinux) {
      _audioPlayer = AudioPlayer();
    }

    const initSettings = InitializationSettings(
      linux: LinuxInitializationSettings(defaultActionName: 'Open'),
      macOS: DarwinInitializationSettings(),
    );

    try {
      await _notificationsPlugin.initialize(settings: initSettings);
    } catch (e) {
      debugPrint('Desktop notifications init warning: $e');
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
    _scheduledTimers[alarmId]?.cancel();

    final duration = scheduledTime.difference(DateTime.now());
    if (duration.isNegative) return;

    _scheduledTimers[alarmId] = Timer(duration, () async {
      _scheduledTimers.remove(alarmId);

      // 1. Show Desktop Notification
      await _showNotification(
        id: alarmId,
        title: 'Medication Reminder',
        body: 'Time to take your scheduled dose.',
      );

      // 2. Play Audio
      await _playAudio(audioPath);
    });
  }

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      const details = NotificationDetails(
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
        linux: LinuxNotificationDetails(),
      );
      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (_) {}

    if (Platform.isLinux) {
      try {
        await Process.run('notify-send', [
          '-u',
          'critical',
          '-i',
          'alarm',
          title,
          body,
        ]);
      } catch (_) {}
    }
  }

  Future<void> _playAudio(String audioPath) async {
    if (Platform.isLinux) {
      await _playLinuxAudio(audioPath);
    } else if (_audioPlayer != null) {
      try {
        if (audioPath.startsWith('assets/')) {
          await _audioPlayer!.setAsset(audioPath);
        } else if (audioPath.isNotEmpty) {
          await _audioPlayer!.setFilePath(audioPath);
        }
        await _audioPlayer!.play();
      } catch (e) {
        debugPrint('Desktop audio error: $e');
      }
    }
  }

  Future<void> _playLinuxAudio(String audioPath) async {
    try {
      _activeAudioProcess?.kill();
      String? physicalPath;

      if (audioPath.startsWith('assets/')) {
        final byteData = await rootBundle.load(audioPath);
        final tempFile = File('${Directory.systemTemp.path}/milya_alarm.mp3');
        await tempFile.writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );
        physicalPath = tempFile.path;
      } else if (File(audioPath).existsSync()) {
        physicalPath = audioPath;
      }

      if (physicalPath != null) {
        _activeAudioProcess = await Process.start('pw-play', [physicalPath]);
      } else {
        stdout.write('\x07');
      }
    } catch (_) {
      stdout.write('\x07');
    }
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    _scheduledTimers[alarmId]?.cancel();
    _scheduledTimers.remove(alarmId);
    _activeAudioProcess?.kill();

    try {
      await _notificationsPlugin.cancel(id: alarmId);
    } catch (_) {}

    if (_audioPlayer != null) {
      try {
        await _audioPlayer!.stop();
      } catch (_) {}
    }
  }
}

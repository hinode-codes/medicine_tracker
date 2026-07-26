import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';

final alarmSoundPathProvider =
    AsyncNotifierProvider<AlarmSoundNotifier, String>(
  AlarmSoundNotifier.new,
);

class AlarmSoundNotifier extends AsyncNotifier<String> {
  static const String _settingKey = 'alarm_sound_path';
  static const String _defaultPath = 'assets/audio/default_alarm.mp3';

  @override
  Future<String> build() async {
    final db = await ref.watch(databaseProvider.future);
    final result = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [_settingKey],
    );

    if (result.isNotEmpty) {
      final value = result.first['value'] as String?;

      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    return _defaultPath;
  }

  Future<void> updateSoundPath(String newPath) async {
    final db = await ref.read(databaseProvider.future);

    await db.rawInsert(
      '''
      INSERT INTO settings (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
    ''',
      [_settingKey, newPath],
    );

    ref.invalidateSelf();
  }
}

// -----------------------------------------------------------------------------
// Snooze Duration Provider & Notifier
// -----------------------------------------------------------------------------

final snoozeDurationMinutesProvider =
    AsyncNotifierProvider<SnoozeDurationNotifier, int>(
  SnoozeDurationNotifier.new,
);

class SnoozeDurationNotifier extends AsyncNotifier<int> {
  static const String _settingKey = 'snooze_duration_minutes';
  static const int _defaultDuration = 1;

  @override
  Future<int> build() async {
    final db = await ref.watch(databaseProvider.future);
    final result = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [_settingKey],
    );

    if (result.isNotEmpty) {
      final valueStr = result.first['value'] as String?;

      if (valueStr != null && valueStr.isNotEmpty) {
        final parsed = int.tryParse(valueStr);
        
        if (parsed != null && parsed > 0) {
          return parsed;
        }
      }
    }

    return _defaultDuration;
  }

  Future<void> updateSnoozeDuration(int minutes) async {
    if (minutes <= 0) {
      return;
    }

    final db = await ref.read(databaseProvider.future);

    await db.rawInsert(
      '''
      INSERT INTO settings (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
    ''',
      [_settingKey, minutes.toString()],
    );

    ref.invalidateSelf();
  }
}
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Requests all necessary permissions for alarms and notifications.
  /// Returns `true` if all critical permissions are granted.
  Future<bool> requestAlarmPermissions() async {
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      return await _requestAndroidPermissions();
    } else if (Platform.isIOS) {
      return await _requestIOSPermissions();
    }

    return true;
  }

  /// Checks if critical alarm permissions are currently granted
  Future<bool> hasAlarmPermissions() async {
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      final notificationStatus = await Permission.notification.status;
      final exactAlarmStatus = await Permission.scheduleExactAlarm.status;

      return notificationStatus.isGranted && exactAlarmStatus.isGranted;
    } else if (Platform.isIOS) {
      return await Permission.notification.isGranted;
    }

    return true;
  }

  /// Android-specific permission pipeline
  Future<bool> _requestAndroidPermissions() async {
    // 1. POST_NOTIFICATIONS (Android 13+ / API 33+)
    PermissionStatus notificationStatus = await Permission.notification.status;
    if (!notificationStatus.isGranted) {
      notificationStatus = await Permission.notification.request();
    }

    // 2. SCHEDULE_EXACT_ALARM (Android 12+ / API 31+)
    PermissionStatus exactAlarmStatus =
        await Permission.scheduleExactAlarm.status;
    if (!exactAlarmStatus.isGranted) {
      exactAlarmStatus = await Permission.scheduleExactAlarm.request();
    }

    // 3. IGNORE BATTERY OPTIMIZATIONS (Prevents OS from killing scheduled background alarms)
    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    }

    return notificationStatus.isGranted && exactAlarmStatus.isGranted;
  }

  /// iOS-specific permission pipeline
  Future<bool> _requestIOSPermissions() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  /// Opens native app settings if permissions are permanently denied
  Future<bool> openSettings() async {
    return await openAppSettings();
  }
}

// Riverpod Provider
final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:milya_medicine_tracker/data/services/desktop_alarm_service.dart';
import 'package:milya_medicine_tracker/data/services/mobile_alarm_service.dart';
import 'package:milya_medicine_tracker/data/services/web_alarm_service.dart';
import 'package:milya_medicine_tracker/domain/services/alarm_service.dart';

class AlarmServiceFactory {
  static AlarmService create() {
    if (kIsWeb) {
      return WebAlarmService();
    }
    
    if (Platform.isAndroid || Platform.isIOS) {
      return MobileAlarmService();
    }
    
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return DesktopAlarmService();
    }
    
    throw UnsupportedError('Unsupported platform for alarms');
  }
}
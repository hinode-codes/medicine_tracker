import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:milya_medicine_tracker/data/services/next_dose_scheduler.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';
import 'package:milya_medicine_tracker/presentation/screens/alarm_ring_screen.dart';
import 'package:milya_medicine_tracker/presentation/screens/daily_timeline_screen.dart';
import 'package:milya_medicine_tracker/presentation/theme/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Alarm.init();

  runApp(const ProviderScope(child: MedicationTrackerApp()));
}

class MedicationTrackerApp extends ConsumerStatefulWidget {
  const MedicationTrackerApp({super.key});

  @override
  ConsumerState<MedicationTrackerApp> createState() =>
      _MedicationTrackerAppState();
}

class _MedicationTrackerAppState extends ConsumerState<MedicationTrackerApp>
    with WidgetsBindingObserver {
  StreamSubscription? _ringSubscription;
  final Set<int> _activeRingingAlarmIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // 1. Run catch-up immediately when the app launches
    _runCatchUp();

    // 2. Listen for alarms that ring while the app is active/open
    _listenToAlarms();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ringSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Run catch-up whenever the user re-opens or switches back to the app
    if (state == AppLifecycleState.resumed) {
      _runCatchUp();
    }
  }

  Future<void> _runCatchUp() async {
    final db = await ref.read(databaseProvider.future);
    final alarmService = ref.read(alarmServiceProvider);

    final scheduler = NextDoseScheduler(db: db, alarmService: alarmService);
    await scheduler.catchUpMissedDoses();

    ref.invalidate(dailyTimelineProvider);
  }

  void _listenToAlarms() {
    _ringSubscription = Alarm.ringing.listen((alarmSet) async {
      for (final alarm in alarmSet.alarms) {
        final alarmId = alarm.id;

        if (_activeRingingAlarmIds.contains(alarmId)) {
          continue;
        }

        _activeRingingAlarmIds.add(alarmId);
        final scheduledTime = alarm.dateTime;
        final db = await ref.read(databaseProvider.future);

        final List<Map<String, dynamic>> maps = await db.query(
          'medications',
          where: 'is_active = 1',
        );

        final allMedications =
            maps.map((map) => Medication.fromMap(map)).toList();

        final slotMedications = allMedications.where((med) {
          final nextTime = NextDoseScheduler.calculateNextDoseTime(
            med,
            relativeTo: scheduledTime.subtract(const Duration(seconds: 1)),
          );

          if (nextTime == null) return false;
          return nextTime.difference(scheduledTime).inMinutes.abs() == 0;
        }).toList();

        final medicationsToPass =
            slotMedications.isNotEmpty ? slotMedications : allMedications;

        if (!mounted) {
          _activeRingingAlarmIds.remove(alarmId);
          return;
        }

        while (navigatorKey.currentState == null) {
          await Future.delayed(const Duration(milliseconds: 100));
        }

        navigatorKey.currentState
            ?.push(
              MaterialPageRoute(
                builder: (context) => AlarmRingScreen(
                  alarmId: alarmId,
                  scheduledTime: scheduledTime,
                  medications: medicationsToPass,
                  onDismiss: () {
                    _activeRingingAlarmIds.remove(alarmId);
                  },
                ),
              ),
            )
            .then((_) {
              _activeRingingAlarmIds.remove(alarmId);
            });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medication Tracker',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const DailyTimelineScreen(),
    );
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:milya_medicine_tracker/data/services/next_dose_scheduler.dart';
import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';

class AlarmRingScreen extends ConsumerStatefulWidget {
  final int alarmId;
  final DateTime scheduledTime;
  final List<Medication> medications;
  final VoidCallback? onDismiss;

  const AlarmRingScreen({
    super.key,
    required this.alarmId,
    required this.scheduledTime,
    required this.medications,
    this.onDismiss,
  });

  @override
  ConsumerState<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends ConsumerState<AlarmRingScreen> {
  bool _isHandlingAction = false;
  
  void _dismissScreen() {
    widget.onDismiss?.call();
    if (mounted && Navigator.canPop(context)) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleAction(AlarmAction action) async {
    if (_isHandlingAction) {
      return;
    }

    setState(() => _isHandlingAction = true);

    final db = await ref.read(databaseProvider.future);
    final repo = ref.read(complianceRepositoryProvider(db));
    final alarmService = ref.read(alarmServiceProvider);

    await alarmService.cancelAlarm(widget.alarmId);

    if (action == AlarmAction.snoozed) {
      final settings = await ref.read(settingsProvider.future);
      final snoozeMinutes =
          int.tryParse(settings['snooze_duration_minutes'] ?? '1') ?? 1;
      final medNames = widget.medications.map((m) => m.name).toList();
      final audioPath =
          settings['alarm_sound_path'] ?? 'assets/audio/default_alarm.mp3';

      final snoozedTime = DateTime.now().add(Duration(minutes: snoozeMinutes));
      final snoozeAlarmId = NextDoseScheduler.getSlotAlarmId(snoozedTime);

      await alarmService.scheduleDoseAlarm(
        alarmId: snoozeAlarmId,
        scheduledTime: snoozedTime,
        audioPath: audioPath,
        medicationNames: medNames,
      );
    } else {
      for (final med in widget.medications) {
        if (med.id != null) {
          await repo.logAlarmAction(
            medicationId: med.id!,
            scheduledTime: widget.scheduledTime,
            action: action,
          );
        }
      }

      final scheduler = NextDoseScheduler(db: db, alarmService: alarmService);
      await scheduler.scheduleNextForGroup(widget.medications);
    }

    ref.invalidate(dailyTimelineProvider);

    _dismissScreen();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timeFormatted = DateFormat.jm().format(widget.scheduledTime);

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerHighest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 24.0),
              Icon(Icons.alarm_on, size: 96.0, color: colorScheme.primary),
              const SizedBox(height: 16.0),
              Text(
                'MEDICATION REMINDER',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                timeFormatted,
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 24.0),
              Expanded(
                child: ListView.separated(
                  itemCount: widget.medications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8.0),
                  itemBuilder: (context, index) {
                    final med = widget.medications[index];

                    return Card(
                      elevation: 0,
                      color: colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.0),
                        side: BorderSide(color: colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8.0),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                              child: Icon(
                                Icons.medication_rounded,
                                size: 24.0,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 16.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.name,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurface,
                                        ),
                                  ),
                                  const SizedBox(height: 4.0),
                                  Text(
                                    '${med.dosageValue} ${med.dosageUnit}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (med.notes != null &&
                                      med.notes!.isNotEmpty) ...[
                                    const SizedBox(height: 8.0),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          size: 16.0,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4.0),
                                        Expanded(
                                          child: Text(
                                            med.notes!,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16.0),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error),
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      onPressed: _isHandlingAction
                          ? null
                          : () => _handleAction(AlarmAction.skipped),
                      icon: const Icon(Icons.close, size: 20.0),
                      label: const Text('SKIP'),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      onPressed: _isHandlingAction
                          ? null
                          : () => _handleAction(AlarmAction.snoozed),
                      icon: const Icon(Icons.snooze, size: 20.0),
                      label: const Text('SNOOZE'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.tertiary,
                    foregroundColor: colorScheme.onTertiary,
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  onPressed: _isHandlingAction
                      ? null
                      : () => _handleAction(AlarmAction.taken),
                  icon: const Icon(Icons.check, size: 24.0),
                  label: const Text('TAKE ALL'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

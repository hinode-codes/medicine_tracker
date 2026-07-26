import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:milya_medicine_tracker/data/services/next_dose_scheduler.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';

class ManageMedicationsBottomSheet extends ConsumerStatefulWidget {
  const ManageMedicationsBottomSheet({super.key});

  @override
  ConsumerState<ManageMedicationsBottomSheet> createState() =>
      _ManageMedicationsBottomSheetState();
}

class _ManageMedicationsBottomSheetState
    extends ConsumerState<ManageMedicationsBottomSheet> {
  Future<bool> _confirmAndDeleteMedication(
    BuildContext context,
    WidgetRef ref,
    int medicationId,
    String medicationName,
  ) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Medication?'),
        content: Text(
          'Are you sure you want to delete "$medicationName"?\n\n'
          'This will recalculate scheduled alarms and remove all dose logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return false;
    }

    if (!context.mounted) {
      return false;
    }

    try {
      final db = await ref.read(databaseProvider.future);
      final alarmService = ref.read(alarmServiceProvider);

      // Find current active slot alarm before deletion
      final activeRowsBefore = await db.query(
        'medications',
        where: 'is_active = 1',
      );
      final allMedsBefore =
          activeRowsBefore.map((e) => Medication.fromMap(e)).toList();

      DateTime? currentEarliestSlot;

      for (final med in allMedsBefore) {
        final nextTime = NextDoseScheduler.calculateNextDoseTime(med);

        if (nextTime != null) {
          if (currentEarliestSlot == null ||
              nextTime.isBefore(currentEarliestSlot)) {
            currentEarliestSlot = nextTime;
          }
        }
      }

      // Cancel current scheduled slot alarm before modifying database
      if (currentEarliestSlot != null) {
        final slotAlarmId =
            NextDoseScheduler.getSlotAlarmId(currentEarliestSlot);

        try {
          await alarmService.cancelAlarm(slotAlarmId);
        } catch (_) {}
      }

      // Foreign key CASCADE in SQLite automatically deletes related dose_logs
      await db.delete(
        'medications',
        where: 'id = ?',
        whereArgs: [medicationId],
      );

      // Fetch remaining active medications and reschedule next slot
      final remainingRows = await db.query(
        'medications',
        where: 'is_active = 1',
      );
      final remainingMeds =
          remainingRows.map((e) => Medication.fromMap(e)).toList();

      if (remainingMeds.isNotEmpty) {
        final scheduler = NextDoseScheduler(
          db: db,
          alarmService: alarmService,
        );

        await scheduler.scheduleNextForGroup(remainingMeds);
      }

      ref.invalidate(dailyTimelineProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Removed "$medicationName" and updated scheduled alarms.'),
          ),
        );
      }

      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting medication: $e'),
            backgroundColor: colorScheme.error,
          ),
        );
      }

      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ref
          .read(databaseProvider.future)
          .then((db) => db.query('medications')),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200.0,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final medications = snapshot.data ?? [];

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Manage Medications',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(),
              if (medications.isEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32.0),
                  child: Center(
                    child: Text('No active medications configured.'),
                  ),
                ),
              ] else ...[
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: medications.length,
                  itemBuilder: (context, index) {
                    final med = medications[index];
                    final id = med['id'] as int;
                    final name = med['name'] as String;
                    final dosage =
                        '${med['dosage_value']} ${med['dosage_unit']}';

                    return ListTile(
                      leading: Icon(
                        Icons.medication,
                        color: colorScheme.primary,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text('Dosage: $dosage'),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: colorScheme.error,
                        ),
                        tooltip: 'Delete Medication',
                        onPressed: () async {
                          final deleted = await _confirmAndDeleteMedication(
                            context,
                            ref,
                            id,
                            name,
                          );

                          if (deleted && mounted) {
                            setState(() {}); // Refreshes the list UI without closing sheet
                          }
                        },
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
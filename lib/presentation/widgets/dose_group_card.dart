import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';
import 'package:milya_medicine_tracker/domain/models/dose_slot_item.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';

class DoseGroupCard extends ConsumerWidget {
  final DoseSlot doseSlot;

  const DoseGroupCard({
    super.key,
    required this.doseSlot,
  });

  Future<void> _handleSlotAction(
    BuildContext context,
    WidgetRef ref,
    DoseStatus status,
  ) async {
    final db = await ref.read(databaseProvider.future);
    final repo = ref.read(complianceRepositoryProvider(db));

    for (final item in doseSlot.items) {
      if (item.medication.id != null) {
        await repo.logDoseStatus(
          medicationId: item.medication.id!,
          scheduledTime: doseSlot.scheduledTime,
          status: status,
        );
      }
    }

    ref.invalidate(dailyTimelineProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final formattedTime = DateFormat.jm().format(doseSlot.scheduledTime);

    // Dynamic slot status derivation
    final allTaken = doseSlot.items.every((i) => i.status == DoseStatus.taken);
    final allSkipped = doseSlot.items.every((i) => i.status == DoseStatus.skipped);
    final allMissed = doseSlot.items.every((i) => i.status == DoseStatus.missed);
    final isPending = doseSlot.items.any((i) => i.status == DoseStatus.pending);

    final (statusColor, statusBgColor, statusLabel) = switch (true) {
      _ when allTaken => (
          colorScheme.onTertiaryContainer,
          colorScheme.tertiaryContainer,
          'Completed'
        ),
      _ when allSkipped => (
          colorScheme.onErrorContainer,
          colorScheme.errorContainer,
          'Skipped'
        ),
      _ when allMissed => (
          colorScheme.onErrorContainer,
          colorScheme.errorContainer.withAlpha(128),
          'Missed'
        ),
      _ => (
          colorScheme.onSurfaceVariant,
          colorScheme.surfaceContainerHigh,
          'Pending'
        ),
    };

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), // 8pt grid
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0), // 8pt grid
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0), // 8pt grid
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Scheduled Time + Status Chip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 24.0, // 8pt grid (Standard 24px icon)
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8.0), // 8pt grid
                    Text(
                      formattedTime,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0, // 8pt grid
                    vertical: 4.0,   // Half-step 4pt grid
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(8.0), // 8pt grid
                  ),
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24.0), // 8pt grid

            // Item List: Grouped Medications in this Slot
            ...doseSlot.items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0), // Half-step 4pt grid
                  child: Row(
                    children: [
                      Icon(
                        Icons.medication_outlined,
                        size: 16.0, // 8pt grid (Compact 16px icon)
                        color: colorScheme.secondary,
                      ),
                      const SizedBox(width: 8.0), // 8pt grid
                      Expanded(
                        child: Text(
                          item.medication.name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        item.dosageFormatted,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )),

            // Quick Actions Footer (Only displayed when any item is Pending)
            if (isPending) ...[
              const SizedBox(height: 16.0), // 8pt grid
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(color: colorScheme.error),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, // 8pt grid
                        vertical: 8.0,    // 8pt grid
                      ),
                    ),
                    onPressed: () => _handleSlotAction(
                      context,
                      ref,
                      DoseStatus.skipped,
                    ),
                    icon: const Icon(Icons.close, size: 16.0), // 8pt grid
                    label: const Text('Skip All'),
                  ),
                  const SizedBox(width: 8.0), // 8pt grid
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.tertiary,
                      foregroundColor: colorScheme.onTertiary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, // 8pt grid
                        vertical: 8.0,    // 8pt grid
                      ),
                    ),
                    onPressed: () => _handleSlotAction(
                      context,
                      ref,
                      DoseStatus.taken,
                    ),
                    icon: const Icon(Icons.check, size: 16.0), // 8pt grid
                    label: const Text('Take All'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
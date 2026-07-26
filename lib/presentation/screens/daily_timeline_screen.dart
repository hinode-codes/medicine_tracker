import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';
import 'package:milya_medicine_tracker/presentation/screens/add_medication_screen.dart';
import 'package:milya_medicine_tracker/presentation/screens/settings_screen.dart';
import 'package:milya_medicine_tracker/presentation/widgets/date_selector_strip.dart';
import 'package:milya_medicine_tracker/presentation/widgets/dose_group_card.dart';
import 'package:milya_medicine_tracker/presentation/widgets/manage_medications_bottom_sheet.dart';

class DailyTimelineScreen extends ConsumerWidget {
  const DailyTimelineScreen({super.key});

  void _changeDate(WidgetRef ref, int days) {
    final currentDate = ref.read(selectedDateProvider);

    ref.read(selectedDateProvider.notifier).state = currentDate.add(
      Duration(days: days),
    );
  }

  Future<void> _selectCustomDate(BuildContext context, WidgetRef ref) async {
    final currentDate = ref.read(selectedDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = picked;
    }
  }

  void _showManageMedicationsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => const ManageMedicationsBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selectedDate = ref.watch(selectedDateProvider);
    final timelineAsync = ref.watch(dailyTimelineProvider);

    final isToday = DateUtils.isSameDay(selectedDate, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medication Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Manage Medications',
            onPressed: () => _showManageMedicationsBottomSheet(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          if (!isToday) ...[
            IconButton(
              icon: const Icon(Icons.today),
              tooltip: 'Jump to Today',
              onPressed: () {
                ref.read(selectedDateProvider.notifier).state = DateTime.now();
              },
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          DateSelectorStrip(
            selectedDate: selectedDate,
            onPreviousDay: () => _changeDate(ref, -1),
            onNextDay: () => _changeDate(ref, 1),
            onSelectCustomDate: () => _selectCustomDate(context, ref),
          ),
          Expanded(
            child: timelineAsync.when(
              data: (groups) {
                if (groups.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_available_outlined,
                          size: 64.0,
                          color: colorScheme.outline,
                        ),
                        const SizedBox(height: 16.0),
                        Text(
                          'No medications scheduled for this day',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    return ref.refresh(dailyTimelineProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      return DoseGroupCard(doseSlot: groups[index]);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(
                child: Text(
                  'Failed to load schedule: $err',
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddMedicationScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Dose'),
      ),
    );
  }
}

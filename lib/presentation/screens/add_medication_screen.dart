import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:milya_medicine_tracker/core/utils/date_time_picker.dart';
import 'package:milya_medicine_tracker/core/utils/form_vaildators.dart';
import 'package:milya_medicine_tracker/data/services/next_dose_scheduler.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';
import 'package:milya_medicine_tracker/presentation/providers/app_providers.dart';
import 'package:milya_medicine_tracker/presentation/widgets/interval_preset_selector.dart';

class AddMedicationScreen extends ConsumerStatefulWidget {
  const AddMedicationScreen({super.key});

  @override
  ConsumerState<AddMedicationScreen> createState() =>
      _AddMedicationScreenState();
}

class _AddMedicationScreenState extends ConsumerState<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _dosageValueController = TextEditingController(text: '500');
  final _intervalHoursController = TextEditingController(text: '8');
  final _durationDaysController = TextEditingController(text: '7');
  final _notesController = TextEditingController();

  String _dosageUnit = 'mg';
  DateTime _startTime = DateTime.now().add(const Duration(minutes: 5));

  static const List<int> _presetIntervals = [1, 2, 4, 6, 8, 12, 24];

  @override
  void dispose() {
    _nameController.dispose();
    _dosageValueController.dispose();
    _intervalHoursController.dispose();
    _durationDaysController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  Future<void> _pickStartDateTime() async {
    final picked = await showDateTimePicker(
      context: context,
      initialDateTime: _startTime,
    );

    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _saveMedication() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final db = await ref.read(databaseProvider.future);
    final alarmService = ref.read(alarmServiceProvider);

    final medication = Medication(
      name: _nameController.text.trim(),
      dosageValue: double.parse(_dosageValueController.text),
      dosageUnit: _dosageUnit,
      startTime: _startTime,
      intervalHours: int.parse(_intervalHoursController.text.trim()),
      durationDays: int.parse(_durationDaysController.text.trim()),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: DateTime.now(),
    );

    final medId = await db.insert('medications', medication.toMap());

    final savedMedication = Medication(
      id: medId,
      name: medication.name,
      dosageValue: medication.dosageValue,
      dosageUnit: medication.dosageUnit,
      startTime: medication.startTime,
      intervalHours: medication.intervalHours,
      durationDays: medication.durationDays,
      notes: medication.notes,
      isActive: medication.isActive,
      createdAt: medication.createdAt,
    );

    final scheduler = NextDoseScheduler(db: db, alarmService: alarmService);

    await scheduler.onMedicationAdded(savedMedication);

    ref.invalidate(dailyTimelineProvider);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final formattedStart = DateFormat(
      'EEE, MMM d, yyyy - hh:mm a',
    ).format(_startTime);
    final currentInterval = int.tryParse(_intervalHoursController.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Medication Schedule')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            Text('Medication Details', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16.0),

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Medication Name',
                hintText: 'e.g., Amoxicillin, Paracetamol',
                border: OutlineInputBorder(),
              ),
              validator: (v) => FormValidators.required(v, 'medication name'),
            ),
            const SizedBox(height: 16.0),

            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _dosageValueController,
                    decoration: const InputDecoration(
                      labelText: 'Dosage Value',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (v) => FormValidators.positiveDouble(
                      v,
                      'dosage value',
                    ),
                  ),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _dosageUnit,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      border: OutlineInputBorder(),
                    ),
                    items: ['mg', 'ml', 'tablets', 'capsules', 'drops']
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) => setState(() => _dosageUnit = v!),
                  ),
                ),
              ],
            ),

            const Divider(height: 48.0),

            Text('Schedule & Recurrence', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16.0),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.calendar_today, color: colorScheme.primary),
              title: const Text('First Dose Start Time'),
              subtitle: Text(
                formattedStart,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: OutlinedButton(
                onPressed: _pickStartDateTime,
                child: const Text('Set Time'),
              ),
            ),
            const SizedBox(height: 24.0),

            TextFormField(
              controller: _intervalHoursController,
              decoration: const InputDecoration(
                labelText: 'Dose Interval (Every N hours)',
                hintText: 'e.g., 8',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.repeat),
                suffixText: 'hours',
              ),
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              validator: (v) => FormValidators.positiveInt(
                v,
                'interval in hours',
              ),
            ),
            const SizedBox(height: 12.0),

            IntervalPresetSelector(
              presets: _presetIntervals,
              selectedInterval: currentInterval,
              onIntervalSelected: (hours) {
                setState(() {
                  _intervalHoursController.text = hours.toString();
                });
              },
            ),
            const SizedBox(height: 24.0),

            TextFormField(
              controller: _durationDaysController,
              decoration: const InputDecoration(
                labelText: 'Duration (Days)',
                hintText: 'How many days will you take this?',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.date_range),
                suffixText: 'days',
              ),
              keyboardType: TextInputType.number,
              validator: (v) => FormValidators.positiveInt(
                v,
                'duration in days',
              ),
            ),

            const Divider(height: 48.0),

            Text('Instructions', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16.0),

            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Custom Notes / Instructions (Optional)',
                hintText: 'e.g., Take with food or water',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 32.0),

            FilledButton.icon(
              onPressed: _saveMedication,
              icon: const Icon(Icons.alarm_add),
              label: const Text('Save & Schedule Alarm'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
            ),
            const SizedBox(height: 24.0),
          ],
        ),
      ),
    );
  }
}
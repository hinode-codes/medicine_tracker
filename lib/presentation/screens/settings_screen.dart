import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:milya_medicine_tracker/presentation/providers/settings_provider.dart';
import 'package:milya_medicine_tracker/presentation/widgets/audio_picker_tile.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showSnoozeDialog(
    BuildContext context,
    WidgetRef ref,
    int currentMinutes,
  ) async {
    final controller = TextEditingController(text: currentMinutes.toString());
    final formKey = GlobalKey<FormState>();

    final selectedMinutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Snooze Duration'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Duration (minutes)',
              suffixText: 'min',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a duration';
              }
              final parsed = int.tryParse(value.trim());
              if (parsed == null || parsed <= 0) {
                return 'Enter a value greater than 0';
              }
              if (parsed > 60) {
                return 'Maximum snooze duration is 60 min';
              }

              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                final minutes = int.parse(controller.text.trim());
                Navigator.of(ctx).pop(minutes);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (selectedMinutes != null && context.mounted) {
      await ref
          .read(snoozeDurationMinutesProvider.notifier)
          .updateSnoozeDuration(selectedMinutes);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Snooze duration updated to $selectedMinutes minutes'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final alarmPathAsync = ref.watch(alarmSoundPathProvider);
    final snoozeAsync = ref.watch(snoozeDurationMinutesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Text(
              'Notification & Alarms',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          alarmPathAsync.when(
            data: (path) {
              return AudioPickerTile(
                selectedAudioPath: path,
                onAudioSelected: (newPath) async {
                  await ref
                      .read(alarmSoundPathProvider.notifier)
                      .updateSoundPath(newPath);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Alarm tone updated to "${newPath.split('/').last}"',
                        ),
                      ),
                    );
                  }
                },
              );
            },
            loading: () => const ListTile(
              leading: Icon(Icons.music_note_rounded),
              title: Text('Alarm Tone'),
              subtitle: Text('Loading current sound...'),
              trailing: SizedBox(
                width: 20.0,
                height: 20.0,
                child: CircularProgressIndicator(strokeWidth: 2.0),
              ),
            ),
            error: (err, stack) => ListTile(
              leading: Icon(
                Icons.error_outline,
                color: colorScheme.error,
              ),
              title: const Text('Alarm Tone'),
              subtitle: Text('Error: $err'),
            ),
          ),
          snoozeAsync.when(
            data: (minutes) => ListTile(
              leading: const Icon(Icons.snooze_rounded),
              title: const Text('Snooze Duration'),
              subtitle: Text('$minutes minutes'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showSnoozeDialog(context, ref, minutes),
            ),
            loading: () => const ListTile(
              leading: Icon(Icons.snooze_rounded),
              title: Text('Snooze Duration'),
              subtitle: Text('Loading duration...'),
              trailing: SizedBox(
                width: 20.0,
                height: 20.0,
                child: CircularProgressIndicator(strokeWidth: 2.0),
              ),
            ),
            error: (err, stack) => ListTile(
              leading: Icon(
                Icons.error_outline,
                color: colorScheme.error,
              ),
              title: const Text('Snooze Duration'),
              subtitle: Text('Error: $err'),
            ),
          ),
          const Divider(height: 32.0),
        ],
      ),
    );
  }
}
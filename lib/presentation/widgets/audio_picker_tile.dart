import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class AudioPickerTile extends StatelessWidget {
  final String selectedAudioPath;
  final ValueChanged<String> onAudioSelected;

  const AudioPickerTile({
    super.key,
    required this.selectedAudioPath,
    required this.onAudioSelected,
  });

  Future<void> _pickAudioFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac'],
    );

    if (result != null && result.files.single.path != null) {
      onAudioSelected(result.files.single.path!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCustom = !selectedAudioPath.startsWith('assets/');

    return ListTile(
      leading: Icon(
        Icons.music_note_rounded,
        color: colorScheme.primary,
      ),
      title: Text(
        'Alarm Tone',
        style: theme.textTheme.titleMedium,
      ),
      subtitle: Text(
        isCustom ? selectedAudioPath.split('/').last : 'Default App Tone',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: TextButton.icon(
        onPressed: _pickAudioFile,
        icon: const Icon(Icons.folder_open),
        label: Text(isCustom ? 'Change' : 'Custom'),
      ),
    );
  }
}
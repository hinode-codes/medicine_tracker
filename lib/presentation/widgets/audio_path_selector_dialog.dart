import 'package:flutter/material.dart';

class AudioPathOption {
  final String label;
  final String path;

  const AudioPathOption({
    required this.label,
    required this.path,
  });
}

class AudioPathSelectorDialog extends StatefulWidget {
  final String currentPath;

  const AudioPathSelectorDialog({
    super.key,
    required this.currentPath,
  });

  static const List<AudioPathOption> presets = [
    AudioPathOption(
      label: 'Default Alarm',
      path: 'assets/audio/default_alarm.mp3',
    ),
    AudioPathOption(
      label: 'Gentle Chime',
      path: 'assets/audio/gentle_chime.mp3',
    ),
    AudioPathOption(
      label: 'Classic Bell',
      path: 'assets/audio/classic_bell.mp3',
    ),
    AudioPathOption(
      label: 'Digital Beep',
      path: 'assets/audio/digital_beep.mp3',
    ),
  ];

  @override
  State<AudioPathSelectorDialog> createState() =>
      _AudioPathSelectorDialogState();
}

class _AudioPathSelectorDialogState extends State<AudioPathSelectorDialog> {
  late final TextEditingController _customPathController;
  late String _selectedPath;
  bool _isCustom = false;

  @override
  void initState() {
    super.initState();

    _selectedPath = widget.currentPath;
    _customPathController = TextEditingController(text: widget.currentPath);

    final isPreset = AudioPathSelectorDialog.presets.any(
      (p) => p.path == widget.currentPath,
    );

    if (!isPreset) {
      _isCustom = true;
    }
  }

  @override
  void dispose() {
    _customPathController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Select Alarm Sound'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...AudioPathSelectorDialog.presets.map((preset) {

              return RadioListTile<String>(
                title: Text(preset.label),
                subtitle: Text(
                  preset.path,
                  style: theme.textTheme.bodySmall,
                ),
                value: preset.path,
                groupValue: _isCustom ? null : _selectedPath,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedPath = value;
                      _isCustom = false;
                      _customPathController.text = value;
                    });
                  }
                },
              );
            }),
            const Divider(),
            RadioListTile<bool>(
              title: const Text('Custom Asset / File Path'),
              value: true,
              groupValue: _isCustom,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _isCustom = value;
                  });
                }
              },
            ),
            if (_isCustom) ...[
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  right: 16.0,
                  top: 8.0,
                ),
                child: TextField(
                  controller: _customPathController,
                  decoration: const InputDecoration(
                    labelText: 'Audio File Path',
                    hintText: 'e.g., assets/audio/custom.mp3',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) {
                    _selectedPath = val.trim();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final finalPath = _isCustom
                ? _customPathController.text.trim()
                : _selectedPath;

            if (finalPath.isNotEmpty) {
              Navigator.of(context).pop(finalPath);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
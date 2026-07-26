import 'package:flutter/material.dart';

class IntervalPresetSelector extends StatelessWidget {
  final List<int> presets;
  final int? selectedInterval;
  final ValueChanged<int> onIntervalSelected;

  const IntervalPresetSelector({
    super.key,
    required this.presets,
    required this.selectedInterval,
    required this.onIntervalSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: presets.map((hours) {
        final isSelected = selectedInterval == hours;
        return ChoiceChip(
          label: Text('Every $hours hrs'),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              onIntervalSelected(hours);
            }
          },
        );
      }).toList(),
    );
  }
}
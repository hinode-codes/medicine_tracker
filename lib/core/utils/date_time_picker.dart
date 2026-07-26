import 'package:flutter/material.dart';

Future<DateTime?> showDateTimePicker({
  required BuildContext context,
  required DateTime initialDateTime,
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: initialDateTime,
    firstDate: firstDate ?? DateTime.now().subtract(const Duration(days: 1)),
    lastDate: lastDate ?? DateTime.now().add(const Duration(days: 365)),
  );

  if (pickedDate == null || !context.mounted) {
    return null;
  }

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initialDateTime),
  );

  if (pickedTime == null) {
    return null;
  }
  
  return DateTime(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    pickedTime.hour,
    pickedTime.minute,
  );
}
import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';
import 'package:milya_medicine_tracker/domain/models/medication.dart';

class DoseSlotItem {
  final Medication medication;
  final DoseStatus status;
  final int? logId;

  DoseSlotItem({required this.medication, required this.status, this.logId});

  String get dosageFormatted =>
      '${medication.dosageValue} ${medication.dosageUnit}';
}

class DoseSlot {
  final DateTime scheduledTime;
  final List<DoseSlotItem> items;

  DoseSlot({required this.scheduledTime, required this.items});
}

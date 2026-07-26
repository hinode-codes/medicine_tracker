import 'package:milya_medicine_tracker/domain/enums/dose_enums.dart';

class DoseLog {
  final int? id;
  final int medicationId;
  final DateTime scheduledTime;
  final DoseStatus status;
  final DateTime actionTimestamp;
  final String? notes;

  DoseLog({
    this.id,
    required this.medicationId,
    required this.scheduledTime,
    required this.status,
    required this.actionTimestamp,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'medication_id': medicationId,
        'scheduled_time': scheduledTime.toIso8601String(),
        'status': status.value,
        'action_timestamp': actionTimestamp.toIso8601String(),
        'notes': notes,
      };

  factory DoseLog.fromMap(Map<String, dynamic> map) => DoseLog(
        id: map['id'] as int?,
        medicationId: map['medication_id'] as int,
        scheduledTime: DateTime.parse(map['scheduled_time'] as String),
        status: DoseStatus.fromString(map['status'] as String),
        actionTimestamp: DateTime.parse(map['action_timestamp'] as String),
        notes: map['notes'] as String?,
      );
}
class Medication {
  final int? id;
  final String name;
  final double dosageValue;
  final String dosageUnit;
  final DateTime startTime;
  final int intervalHours;
  final int durationDays;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  Medication({
    this.id,
    required this.name,
    required this.dosageValue,
    required this.dosageUnit,
    required this.startTime,
    required this.intervalHours,
    required this.durationDays,
    this.notes,
    this.isActive = true,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'dosage_value': dosageValue,
    'dosage_unit': dosageUnit,
    'start_time': startTime.toIso8601String(),
    'interval_hours': intervalHours,
    'duration_days': durationDays,
    'notes': notes,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
  };

  factory Medication.fromMap(Map<String, dynamic> map) => Medication(
    id: map['id'] as int?,
    name: map['name'] as String,
    dosageValue: (map['dosage_value'] as num).toDouble(),
    dosageUnit: map['dosage_unit'] as String,
    startTime: DateTime.parse(map['start_time'] as String),
    intervalHours: map['interval_hours'] as int,
    durationDays: map['duration_days'] as int,
    notes: map['notes'] as String?,
    isActive: (map['is_active'] as int) == 1,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

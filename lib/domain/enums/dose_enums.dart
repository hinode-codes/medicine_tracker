/// Represents the log state of an individual dose slot
enum DoseStatus {
  pending('pending'),
  taken('taken'),
  skipped('skipped'),
  missed('missed');

  final String value;
  const DoseStatus(this.value);

  static DoseStatus fromString(String val) {
    return DoseStatus.values.firstWhere(
      (e) => e.value == val,
      orElse: () => DoseStatus.pending,
    );
  }
}

/// Represents immediate user actions taken from an active alarm notification or ringing screen
enum AlarmAction {
  taken('taken'),
  skipped('skipped'),
  snoozed('snoozed');

  final String value;
  const AlarmAction(this.value);

  static AlarmAction fromString(String val) {
    return AlarmAction.values.firstWhere(
      (e) => e.value == val,
      orElse: () => AlarmAction.taken,
    );
  }
}
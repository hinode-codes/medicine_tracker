abstract class ScheduleCalculator {
  static List<DateTime> calculateScheduledTimes({
    required DateTime startTime,
    required int intervalHours,
    required int durationDays,
  }) {
    if (intervalHours <= 0 || durationDays <= 0) {
      return [];
    }
    
    final int totalDoses = (durationDays * 24) ~/ intervalHours;

    return List<DateTime>.generate(
      totalDoses + 1,
      (k) => startTime.add(Duration(hours: k * intervalHours)),
      growable: false,
    );
  }

  /// Formats dosage representation for the snapshot junction record
  static String formatDosageSnapshot(double value, String unit) {
    return '$value $unit';
  }
}
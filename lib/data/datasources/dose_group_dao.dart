import 'package:sqflite/sqflite.dart';

class DoseGroupQueryDao {
  static Future<int?> findGroupIdByTimestamp(
    DatabaseExecutor executor,
    String isoTimestamp,
  ) async {
    final List<Map<String, dynamic>> results = await executor.query(
      'dose_groups',
      columns: ['id'],
      where: 'scheduled_time = ?',
      whereArgs: [isoTimestamp],
      limit: 1,
    );

    if (results.isNotEmpty) {
      return results.first['id'] as int;
    }
    
    return null;
  }
}
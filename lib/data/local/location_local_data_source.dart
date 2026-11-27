import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/location_record.dart';

/// Local store for location samples.
///
/// Rows stay on disk across restarts so unsynced points can be uploaded later.
class LocationLocalDataSource {
  Database? _db;

  Future<void> init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      join(dir, 'locations.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE locations (
            id TEXT PRIMARY KEY,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            timestamp INTEGER NOT NULL,
            is_synced INTEGER NOT NULL,
            retry_count INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('Call init() before using the location database.');
    }
    return db;
  }

  /// Same id is ignored so a sample is never stored twice.
  Future<void> insert(LocationRecord record) async {
    await _database.insert(
      'locations',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<LocationRecord>> getAll() async {
    final rows = await _database.query('locations', orderBy: 'timestamp DESC');
    return rows.map(LocationRecord.fromMap).toList();
  }

  /// Oldest pending row first so sync sends samples in capture order.
  Future<List<LocationRecord>> getPending({int? limit}) async {
    final rows = await _database.query(
      'locations',
      where: 'is_synced = ?',
      whereArgs: const [0],
      orderBy: 'timestamp ASC',
      limit: limit,
    );
    return rows.map(LocationRecord.fromMap).toList();
  }

  Future<int> getPendingCount() async {
    final rows = await _database.rawQuery(
      'SELECT COUNT(*) AS count FROM locations WHERE is_synced = 0',
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final batch = _database.batch();
    for (final id in ids) {
      batch.update(
        'locations',
        const {'is_synced': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> incrementRetry(String id) async {
    await _database.rawUpdate(
      'UPDATE locations SET retry_count = retry_count + 1 WHERE id = ?',
      [id],
    );
  }

  Future<void> clearAll() async {
    await _database.delete('locations');
  }
}

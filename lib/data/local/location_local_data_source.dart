import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/location_record.dart';
import '../models/trip_cursor.dart';

/// Local store for location samples.
///
/// Rows stay on disk across restarts so unsynced points can be uploaded later.
class LocationLocalDataSource {
  Database? _db;

  Future<void> init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      join(dir, 'locations.db'),
      version: 2,
      onCreate: (db, version) async {
        await _createLocations(db);
        await _createSettings(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createSettings(db);
        }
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

  /// The demo switch must survive a restart, or pending rows would look
  /// online again and the "still orange after relaunch" check would not hold.
  Future<void> setSimulateOffline(bool value) async {
    await _database.insert('settings', {
      'key': _simulateOfflineKey,
      'value': value ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// The drive cursor has to outlive a force-close, or the next open starts over.
  Future<void> saveTrip(TripCursor trip) async {
    await _put(_tripActiveKey, trip.active ? 1 : 0);
    await _put(_tripIndexKey, trip.index);
    await _put(_tripLatKey, (trip.latitude * 1000000).round());
    await _put(_tripLngKey, (trip.longitude * 1000000).round());
    await _put(_tripPickupKey, trip.reachedPickup ? 1 : 0);
    await _put(_tripDoneKey, trip.reachedDestination ? 1 : 0);
    await _put(_tripPausedKey, trip.paused ? 1 : 0);
  }

  Future<TripCursor> readTrip() async {
    final active = await _read(_tripActiveKey);
    if (active != 1) {
      return TripCursor.inactive;
    }
    return TripCursor(
      active: true,
      index: await _read(_tripIndexKey) ?? 1,
      latitude: (await _read(_tripLatKey) ?? 0) / 1000000,
      longitude: (await _read(_tripLngKey) ?? 0) / 1000000,
      reachedPickup: await _read(_tripPickupKey) == 1,
      reachedDestination: await _read(_tripDoneKey) == 1,
      paused: await _read(_tripPausedKey) == 1,
    );
  }

  Future<void> clearTrip() {
    return _put(_tripActiveKey, 0);
  }

  Future<bool> getSimulateOffline() async {
    final rows = await _database.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: const [_simulateOfflineKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return false;
    }
    return rows.first['value'] == 1;
  }

  Future<void> _put(String key, int value) {
    return _database.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int?> _read(String key) async {
    final rows = await _database.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final value = rows.first['value'];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return null;
  }
}

const _simulateOfflineKey = 'simulate_offline';
const _tripActiveKey = 'trip_active';
const _tripIndexKey = 'trip_index';
const _tripLatKey = 'trip_lat_e6';
const _tripLngKey = 'trip_lng_e6';
const _tripPickupKey = 'trip_pickup';
const _tripDoneKey = 'trip_done';
const _tripPausedKey = 'trip_paused';

Future<void> _createLocations(Database db) {
  return db.execute('''
    CREATE TABLE locations (
      id TEXT PRIMARY KEY,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      timestamp INTEGER NOT NULL,
      is_synced INTEGER NOT NULL,
      retry_count INTEGER NOT NULL
    )
  ''');
}

Future<void> _createSettings(Database db) {
  return db.execute('''
    CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value INTEGER NOT NULL
    )
  ''');
}

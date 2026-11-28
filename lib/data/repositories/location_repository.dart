import 'dart:async';

import '../local/location_local_data_source.dart';
import '../models/location_record.dart';
import '../models/trip_cursor.dart';
import '../remote/mock_api_client.dart';
import '../services/connectivity_service.dart';

/// Outcome of one sync attempt.
///
/// [success] is false when there is no connection or the upload failed.
/// Records stay on disk either way; only a successful upload marks them synced.
class SyncResult {
  const SyncResult({
    required this.syncedCount,
    required this.failedCount,
    required this.message,
  });

  final int syncedCount;
  final int failedCount;
  final String message;

  bool get success => failedCount == 0 && message != 'no connection';
}

/// Saves samples locally first, then uploads pending ones.
///
/// The id is created once with the record and never changes. If an upload
/// succeeds on the server but the app does not get the response, the retry
/// sends the same id and the server ignores the duplicate.
class LocationRepository {
  LocationRepository({
    required this._local,
    required this._api,
    required this._connectivity,
  });

  final LocationLocalDataSource _local;
  final MockApiClient _api;
  final ConnectivityService _connectivity;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get onChange => _changes.stream;

  Future<void> saveLocation(LocationRecord record) async {
    await _local.insert(record);
    _notify();
  }

  Future<int> getPendingCount() {
    return _local.getPendingCount();
  }

  /// Newest first. The screen lists these without touching the database.
  Future<List<LocationRecord>> getAll() {
    return _local.getAll();
  }

  /// Drops every saved point. Used when the driver resets the demo trip.
  Future<void> clearLocations() async {
    await _local.clearAll();
    _notify();
  }

  Future<void> rememberSimulateOffline(bool value) {
    return _local.setSimulateOffline(value);
  }

  Future<bool> readSimulateOffline() {
    return _local.getSimulateOffline();
  }

  Future<void> saveTrip(TripCursor trip) {
    return _local.saveTrip(trip);
  }

  Future<TripCursor> readTrip() {
    return _local.readTrip();
  }

  Future<void> clearTrip() {
    return _local.clearTrip();
  }

  Future<SyncResult> syncPending() async {
    if (!await _connectivity.isOnline()) {
      const result = SyncResult(
        syncedCount: 0,
        failedCount: 0,
        message: 'no connection',
      );
      _notify();
      return result;
    }

    final pending = await _local.getPending(limit: 20);
    if (pending.isEmpty) {
      const result = SyncResult(
        syncedCount: 0,
        failedCount: 0,
        message: 'nothing to sync',
      );
      _notify();
      return result;
    }

    try {
      await _api.uploadLocations(pending);
      await _local.markSynced(pending.map((record) => record.id).toList());
      final result = SyncResult(
        syncedCount: pending.length,
        failedCount: 0,
        message: 'synced',
      );
      _notify();
      return result;
    } catch (error) {
      for (final record in pending) {
        await _local.incrementRetry(record.id);
      }
      final result = SyncResult(
        syncedCount: 0,
        failedCount: pending.length,
        message: '$error',
      );
      _notify();
      return result;
    }
  }

  void _notify() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }
}

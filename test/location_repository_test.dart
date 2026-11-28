import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tracking/data/local/location_local_data_source.dart';
import 'package:tracking/data/models/location_record.dart';
import 'package:tracking/data/remote/mock_api_client.dart';
import 'package:tracking/data/repositories/location_repository.dart';
import 'package:tracking/data/services/connectivity_service.dart';

class MockConnectivityService extends Mock implements ConnectivityService {}

/// Sqflite stand-in. Same id is ignored, matching ConflictAlgorithm.ignore.
class InMemoryLocationDataSource extends LocationLocalDataSource {
  final List<LocationRecord> _records = [];

  @override
  Future<void> insert(LocationRecord record) async {
    if (_records.any((saved) => saved.id == record.id)) {
      return;
    }
    _records.add(record);
  }

  @override
  Future<List<LocationRecord>> getAll() async {
    final copy = [..._records]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return copy;
  }

  @override
  Future<List<LocationRecord>> getPending({int? limit}) async {
    final pending = _records.where((record) => !record.isSynced).toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (limit == null) {
      return pending;
    }
    return pending.take(limit).toList();
  }

  @override
  Future<int> getPendingCount() async {
    return _records.where((record) => !record.isSynced).length;
  }

  @override
  Future<void> markSynced(List<String> ids) async {
    for (var i = 0; i < _records.length; i++) {
      if (ids.contains(_records[i].id)) {
        _records[i] = _records[i].copyWith(isSynced: true);
      }
    }
  }

  @override
  Future<void> incrementRetry(String id) async {
    final index = _records.indexWhere((record) => record.id == id);
    if (index == -1) {
      return;
    }
    _records[index] = _records[index].copyWith(
      retryCount: _records[index].retryCount + 1,
    );
  }

  @override
  Future<void> clearAll() async {
    _records.clear();
  }

  @override
  Future<void> setSimulateOffline(bool value) async {}

  @override
  Future<bool> getSimulateOffline() async => false;

  /// The upload was accepted, but the app never stored that fact.
  void loseSyncResponse(String id) {
    final index = _records.indexWhere((record) => record.id == id);
    _records[index] = _records[index].copyWith(isSynced: false);
  }
}

void main() {
  late InMemoryLocationDataSource local;
  late MockApiClient api;
  late MockConnectivityService connectivity;
  late LocationRepository repository;

  setUp(() {
    local = InMemoryLocationDataSource();
    api = MockApiClient()..failureRate = 0;
    connectivity = MockConnectivityService();
    repository = LocationRepository(
      local: local,
      api: api,
      connectivity: connectivity,
    );
  });

  LocationRecord sample(String id) {
    return LocationRecord(
      id: id,
      latitude: 28.6139,
      longitude: 77.2090,
      timestamp: DateTime.utc(2026, 11, 27, 12),
    );
  }

  test('saves location locally even when offline', () async {
    when(() => connectivity.isOnline()).thenAnswer((_) async => false);
    final record = sample('offline-1');

    await repository.saveLocation(record);

    final stored = await repository.getAll();
    expect(stored, [record]);
    expect(stored.single.isSynced, isFalse);
    expect(api.receivedIds, isEmpty);
  });

  test('syncPending marks records as synced after successful upload', () async {
    when(() => connectivity.isOnline()).thenAnswer((_) async => true);
    api.failureRate = 0;
    final record = sample('sync-1');
    await repository.saveLocation(record);

    final result = await repository.syncPending();

    expect(result.success, isTrue);
    expect(result.syncedCount, 1);
    final stored = await repository.getAll();
    expect(stored.single.isSynced, isTrue);
    expect(await repository.getPendingCount(), 0);
    expect(api.receivedIds, {'sync-1'});
  });

  test(
    'failed upload keeps records pending and increments retryCount',
    () async {
      when(() => connectivity.isOnline()).thenAnswer((_) async => true);
      api.failureRate = 1;
      final record = sample('fail-1');
      await repository.saveLocation(record);

      final result = await repository.syncPending();

      expect(result.success, isFalse);
      expect(result.failedCount, 1);
      final stored = await repository.getAll();
      expect(stored.single.isSynced, isFalse);
      expect(stored.single.retryCount, 1);
      expect(await repository.getPendingCount(), 1);
      expect(api.receivedIds, isEmpty);
    },
  );

  test(
    'syncing the same record id twice stores it once on the server',
    () async {
      when(() => connectivity.isOnline()).thenAnswer((_) async => true);
      api.failureRate = 0;
      final record = sample('dup-1');
      await repository.saveLocation(record);
      await repository.syncPending();
      // First response never reached the app, so the same id is sent again.
      local.loseSyncResponse(record.id);

      await repository.syncPending();

      expect(api.receivedIds, {'dup-1'});
      expect(api.duplicateAttempts, 1);
    },
  );
}

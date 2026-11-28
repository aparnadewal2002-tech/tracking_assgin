import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tracking/data/remote/mock_api_client.dart';
import 'package:tracking/data/repositories/location_repository.dart';
import 'package:tracking/data/services/connectivity_service.dart';
import 'package:tracking/logic/sync/sync_bloc.dart';

class MockLocationRepository extends Mock implements LocationRepository {}

class MockConnectivityService extends Mock implements ConnectivityService {}

void main() {
  late MockLocationRepository repository;
  late MockConnectivityService connectivity;
  late MockApiClient api;

  setUp(() {
    repository = MockLocationRepository();
    connectivity = MockConnectivityService();
    api = MockApiClient()..failureRate = 0;
    when(() => repository.syncPending()).thenAnswer(
      (_) async =>
          const SyncResult(syncedCount: 1, failedCount: 0, message: 'synced'),
    );
    when(() => repository.getPendingCount()).thenAnswer((_) async => 0);
  });

  blocTest<SyncBloc, SyncState>(
    'ConnectivityChanged(true) triggers syncPending and emits isSyncing true then false',
    build: () =>
        SyncBloc(repository: repository, connectivity: connectivity, api: api),
    act: (bloc) => bloc.add(const ConnectivityChanged(true)),
    expect: () => const [
      SyncState(isOnline: true),
      SyncState(isOnline: true, isSyncing: true),
      SyncState(isOnline: true, isSyncing: false, lastSyncMessage: 'synced'),
    ],
    verify: (_) {
      verify(() => repository.syncPending()).called(1);
    },
  );
}

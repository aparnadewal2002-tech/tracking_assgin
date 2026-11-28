import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/remote/mock_api_client.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/services/connectivity_service.dart';

part 'sync_event.dart';
part 'sync_state.dart';

/// Uploads pending locations and backs off when the server keeps failing.
///
/// Streams only add events. Handlers emit, so every update stays on one path.
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc({
    required this._repository,
    required this._connectivity,
    required this._api,
  }) : super(const SyncState()) {
    on<SyncInitialized>(_onInitialized);
    on<ConnectivityChanged>(_onConnectivityChanged);
    on<SyncRequested>(_onSyncRequested);
    on<SyncRetryRequested>(_onRetryRequested);
    on<SimulateOfflineToggled>(_onSimulateOfflineToggled);
    on<PendingCountRefreshed>(_onPendingCountRefreshed);
  }

  final LocationRepository _repository;
  final ConnectivityService _connectivity;
  final MockApiClient _api;
  StreamSubscription<bool>? _onlineSub;
  StreamSubscription<void>? _changeSub;

  Future<void> _onInitialized(
    SyncInitialized event,
    Emitter<SyncState> emit,
  ) async {
    await _onlineSub?.cancel();
    await _changeSub?.cancel();
    if (isClosed) {
      return;
    }
    // Demo switch must survive restart; apply before the first online check.
    final simulateOffline = await _repository.readSimulateOffline();
    _connectivity.forceOffline = simulateOffline;
    _api.simulateOffline = simulateOffline;
    _onlineSub = _connectivity.onlineStream.listen((isOnline) {
      add(ConnectivityChanged(isOnline));
    });
    _changeSub = _repository.onChange.listen((_) {
      add(const PendingCountRefreshed());
    });
    final pendingCount = await _repository.getPendingCount();
    final isOnline = await _connectivity.isOnline();
    if (emit.isDone) {
      return;
    }
    emit(
      state.copyWith(
        pendingCount: pendingCount,
        isOnline: isOnline,
        simulateOffline: simulateOffline,
      ),
    );
    // Connectivity stream does not emit the current value; sync pending now.
    if (isOnline && pendingCount > 0) {
      add(const SyncRequested());
    }
  }

  void _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<SyncState> emit,
  ) {
    emit(state.copyWith(isOnline: event.isOnline));
    if (event.isOnline) {
      add(const SyncRequested());
    }
  }

  Future<void> _onSyncRequested(
    SyncRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.isSyncing) {
      return;
    }
    emit(state.copyWith(isSyncing: true));
    final result = await _repository.syncPending();
    final pendingCount = await _repository.getPendingCount();
    if (emit.isDone) {
      return;
    }
    emit(
      state.copyWith(
        isSyncing: false,
        pendingCount: pendingCount,
        lastSyncMessage: result.message,
        retryAttempt: result.success ? 0 : state.retryAttempt,
      ),
    );
    if (!result.success && pendingCount > 0) {
      add(const SyncRetryRequested());
    } else if (result.success && pendingCount > 0) {
      // A point saved during the upload is still pending. Send it now.
      add(const SyncRequested());
    }
  }

  Future<void> _onRetryRequested(
    SyncRetryRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (state.retryAttempt >= 3 || !state.isOnline) {
      return;
    }
    final nextAttempt = state.retryAttempt + 1;
    emit(state.copyWith(retryAttempt: nextAttempt));
    // Each miss waits twice as long (2s, then 4s, then 8s). Hitting a
    // struggling server every second makes the outage worse and drains battery.
    await Future<void>.delayed(Duration(seconds: 1 << nextAttempt));
    if (isClosed) {
      return;
    }
    add(const SyncRequested());
  }

  Future<void> _onSimulateOfflineToggled(
    SimulateOfflineToggled event,
    Emitter<SyncState> emit,
  ) async {
    _connectivity.forceOffline = event.value;
    _api.simulateOffline = event.value;
    await _repository.rememberSimulateOffline(event.value);
    if (emit.isDone) {
      return;
    }
    emit(state.copyWith(isOnline: !event.value, simulateOffline: event.value));
    if (!event.value) {
      add(const SyncRequested());
    }
  }

  Future<void> _onPendingCountRefreshed(
    PendingCountRefreshed event,
    Emitter<SyncState> emit,
  ) async {
    final pendingCount = await _repository.getPendingCount();
    if (emit.isDone) {
      return;
    }
    final grew = pendingCount > state.pendingCount;
    final shouldSync = grew && state.isOnline && !state.isSyncing;
    emit(state.copyWith(pendingCount: pendingCount));
    // A new point saved while online should upload without another button tap.
    if (shouldSync) {
      add(const SyncRequested());
    }
  }

  @override
  Future<void> close() async {
    await _onlineSub?.cancel();
    await _changeSub?.cancel();
    return super.close();
  }
}

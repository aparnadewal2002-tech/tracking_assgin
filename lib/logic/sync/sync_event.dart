part of 'sync_bloc.dart';

abstract class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class SyncInitialized extends SyncEvent {
  const SyncInitialized();
}

class ConnectivityChanged extends SyncEvent {
  const ConnectivityChanged(this.isOnline);

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

class SyncRequested extends SyncEvent {
  const SyncRequested();
}

class SyncRetryRequested extends SyncEvent {
  const SyncRetryRequested();
}

class SimulateOfflineToggled extends SyncEvent {
  const SimulateOfflineToggled(this.value);

  final bool value;

  @override
  List<Object?> get props => [value];
}

class PendingCountRefreshed extends SyncEvent {
  const PendingCountRefreshed();
}

part of 'sync_bloc.dart';

class SyncState extends Equatable {
  const SyncState({
    this.isOnline = false,
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncMessage = '',
    this.retryAttempt = 0,
    this.simulateOffline = false,
  });

  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final String lastSyncMessage;
  final int retryAttempt;
  final bool simulateOffline;

  SyncState copyWith({
    bool? isOnline,
    bool? isSyncing,
    int? pendingCount,
    String? lastSyncMessage,
    int? retryAttempt,
    bool? simulateOffline,
  }) {
    return SyncState(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
      retryAttempt: retryAttempt ?? this.retryAttempt,
      simulateOffline: simulateOffline ?? this.simulateOffline,
    );
  }

  @override
  List<Object?> get props => [
    isOnline,
    isSyncing,
    pendingCount,
    lastSyncMessage,
    retryAttempt,
    simulateOffline,
  ];
}

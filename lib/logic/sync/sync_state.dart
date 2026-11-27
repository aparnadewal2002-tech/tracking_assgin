part of 'sync_bloc.dart';

class SyncState extends Equatable {
  const SyncState({
    this.isOnline = false,
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncMessage = '',
    this.retryAttempt = 0,
  });

  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final String lastSyncMessage;
  final int retryAttempt;

  SyncState copyWith({
    bool? isOnline,
    bool? isSyncing,
    int? pendingCount,
    String? lastSyncMessage,
    int? retryAttempt,
  }) {
    return SyncState(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
      retryAttempt: retryAttempt ?? this.retryAttempt,
    );
  }

  @override
  List<Object?> get props => [
    isOnline,
    isSyncing,
    pendingCount,
    lastSyncMessage,
    retryAttempt,
  ];
}

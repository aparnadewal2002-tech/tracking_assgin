import 'package:flutter/material.dart';

/// Summary of tracking and sync. Values come from bloc state.
class StatusCard extends StatelessWidget {
  const StatusCard({
    required this.isTracking,
    required this.isOnline,
    required this.pendingCount,
    required this.syncedCount,
    required this.isSyncing,
    required this.lastSyncMessage,
    super.key,
  });

  final bool isTracking;
  final bool isOnline;
  final int pendingCount;
  final int syncedCount;
  final bool isSyncing;
  final String lastSyncMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(isTracking ? 'Tracking' : 'Stopped')),
                Chip(
                  avatar: Icon(
                    isOnline ? Icons.cloud_done : Icons.cloud_off,
                    size: 18,
                  ),
                  label: Text(isOnline ? 'Online' : 'Offline'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Pending: $pendingCount', style: theme.textTheme.titleMedium),
            Text('Synced: $syncedCount', style: theme.textTheme.titleMedium),
            if (isSyncing) ...[
              const SizedBox(height: 8),
              Text('Syncing…', style: theme.textTheme.bodyLarge),
            ],
            if (lastSyncMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(lastSyncMessage, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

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
    this.simulateOffline = false,
    this.onSimulateOfflineChanged,
    this.onSyncNow,
    super.key,
  });

  final bool isTracking;
  final bool isOnline;
  final int pendingCount;
  final int syncedCount;
  final bool isSyncing;
  final String lastSyncMessage;
  final bool simulateOffline;
  final ValueChanged<bool>? onSimulateOfflineChanged;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
                _StatusChip(
                  icon: isTracking
                      ? Icons.gps_fixed_rounded
                      : Icons.gps_off_rounded,
                  label: isTracking ? 'Tracking' : 'Stopped',
                  filled: isTracking,
                ),
                const _StatusChip(
                  icon: Icons.directions_car_rounded,
                  label: 'Car',
                ),
                _StatusChip(
                  icon: isOnline
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  label: isOnline ? 'Online' : 'Offline',
                  filled: isOnline,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _CountTile(
                    icon: Icons.schedule_rounded,
                    value: Text(
                      'Pending: $pendingCount',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountTile(
                    icon: Icons.check_circle_outline_rounded,
                    value: Text(
                      'Synced: $syncedCount',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            if (onSimulateOfflineChanged != null) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Simulate offline'),
                subtitle: const Text('Keep points pending without turning Wi‑Fi off'),
                value: simulateOffline,
                onChanged: onSimulateOfflineChanged,
              ),
            ],
            if (onSyncNow != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: isSyncing ? null : onSyncNow,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Sync Now'),
                ),
              ),
            ],
            if (isSyncing) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Syncing…', style: theme.textTheme.bodyLarge),
                ],
              ),
            ],
            if (lastSyncMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                lastSyncMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = filled ? scheme.onPrimary : scheme.onSurface;
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(icon, size: 18, color: foreground),
      label: Text(label),
      backgroundColor: filled ? scheme.primary : scheme.surfaceContainerHighest,
      labelStyle: TextStyle(color: foreground),
      side: BorderSide.none,
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({required this.icon, required this.value});

  final IconData icon;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Flexible(child: value),
          ],
        ),
      ),
    );
  }
}

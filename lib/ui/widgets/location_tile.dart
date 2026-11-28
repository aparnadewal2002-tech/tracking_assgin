import 'package:material_ui/material_ui.dart';

import '../../data/models/location_record.dart';

/// One saved point. A check means the server accepted it.
class LocationTile extends StatelessWidget {
  const LocationTile({required this.record, super.key});

  final LocationRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final synced = record.isSynced;
    final tone = synced ? scheme.primary : const Color(0xFFB45309);
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(
          synced ? Icons.check_circle : Icons.schedule,
          color: tone,
          semanticLabel: synced ? 'synced' : 'pending',
        ),
        title: Text(
          '${record.latitude.toStringAsFixed(5)}, ${record.longitude.toStringAsFixed(5)}',
          style: theme.textTheme.bodyLarge,
        ),
        subtitle: Text(_clock(record.timestamp)),
        trailing: record.retryCount > 0
            ? Text(
                'Retries ${record.retryCount}',
                style: theme.textTheme.labelMedium?.copyWith(color: tone),
              )
            : null,
      ),
    );
  }
}

String _clock(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  final second = local.second.toString().padLeft(2, '0');
  return '$hour:$minute:$second';
}

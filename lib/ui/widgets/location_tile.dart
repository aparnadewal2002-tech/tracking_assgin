import 'package:flutter/material.dart';

import '../../data/models/location_record.dart';

/// One saved point. A check means the server accepted it.
class LocationTile extends StatelessWidget {
  const LocationTile({required this.record, super.key});

  final LocationRecord record;

  @override
  Widget build(BuildContext context) {
    final synced = record.isSynced;
    return ListTile(
      leading: Icon(
        synced ? Icons.check_circle : Icons.schedule,
        color: synced ? Colors.green : Colors.orange,
        semanticLabel: synced ? 'synced' : 'pending',
      ),
      title: Text(
        '${record.latitude.toStringAsFixed(5)}, ${record.longitude.toStringAsFixed(5)}',
      ),
      subtitle: Text(_clock(record.timestamp)),
      trailing: record.retryCount > 0
          ? Text('Retries ${record.retryCount}')
          : null,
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

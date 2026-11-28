import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/tracking/tracking_bloc.dart';
import 'widgets/location_tile.dart';

/// Every saved point. The home list stays short; this screen scrolls them all.
class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All points')),
      body: BlocBuilder<TrackingBloc, TrackingState>(
        builder: (context, tracking) {
          final records = tracking.records;
          if (records.isEmpty) {
            return const Center(child: Text('No locations yet'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: records.length,
            separatorBuilder: (context, index) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final record = records[index];
              return LocationTile(key: ValueKey(record.id), record: record);
            },
          );
        },
      ),
    );
  }
}

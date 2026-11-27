import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/sync/sync_bloc.dart';
import '../logic/tracking/tracking_bloc.dart';
import 'widgets/location_tile.dart';
import 'widgets/status_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver tracking')),
      body: BlocBuilder<TrackingBloc, TrackingState>(
        builder: (context, tracking) {
          return BlocBuilder<SyncBloc, SyncState>(
            builder: (context, sync) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  children: [
                    StatusCard(
                      isTracking: tracking.isTracking,
                      isOnline: sync.isOnline,
                      pendingCount: sync.pendingCount,
                      syncedCount: tracking.syncedCount,
                      isSyncing: sync.isSyncing,
                      lastSyncMessage: sync.lastSyncMessage,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              context.read<TrackingBloc>().add(
                                tracking.isTracking
                                    ? const TrackingStopped()
                                    : const TrackingStarted(),
                              );
                            },
                            child: Text(
                              tracking.isTracking
                                  ? 'Stop Tracking'
                                  : 'Start Tracking',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: () {
                              context.read<SyncBloc>().add(
                                const SyncRequested(),
                              );
                            },
                            child: const Text('Sync Now'),
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Simulate offline'),
                      value: sync.simulateOffline,
                      onChanged: (value) {
                        context.read<SyncBloc>().add(
                          SimulateOfflineToggled(value),
                        );
                      },
                    ),
                    Expanded(
                      child: tracking.records.isEmpty
                          ? const Center(child: Text('No locations yet'))
                          : ListView.separated(
                              itemCount: tracking.records.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final record = tracking.records[index];
                                return LocationTile(
                                  key: ValueKey(record.id),
                                  record: record,
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

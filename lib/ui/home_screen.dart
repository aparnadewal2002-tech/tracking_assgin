import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/location_record.dart';
import '../logic/order/order_bloc.dart';
import '../logic/sync/sync_bloc.dart';
import '../logic/tracking/tracking_bloc.dart';
import 'order_prompt.dart';
import 'points_screen.dart';
import 'widgets/live_map.dart';
import 'widgets/location_tile.dart';
import 'widgets/status_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Side-by-side only when both the controls and the map stay usable.
  static const _wideWidth = 840.0;

  @override
  Widget build(BuildContext context) {
    return _OrderPromptHost(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Driver tracking'),
          actions: const [_DriverProfile()],
        ),
        body: BlocBuilder<TrackingBloc, TrackingState>(
          builder: (context, tracking) {
            return BlocBuilder<SyncBloc, SyncState>(
              builder: (context, sync) {
                return SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= _wideWidth;
                      final summary = _Summary(tracking: tracking, sync: sync);
                      final points = _PointsList(records: tracking.records);
                      final pad = wide ? 20.0 : 16.0;

                      if (wide) {
                        return Padding(
                          padding: EdgeInsets.all(pad),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 400,
                                child: ListView(
                                  children: [
                                    summary,
                                    const SizedBox(height: 12),
                                    _PointsList(
                                      records: tracking.records,
                                      expand: false,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _MapFrame(records: tracking.records),
                              ),
                            ],
                          ),
                        );
                      }

                      // Short landscape phones cannot pin a map and a list.
                      if (constraints.maxHeight < 560) {
                        return ListView(
                          padding: EdgeInsets.fromLTRB(pad, 12, pad, 12),
                          children: [
                            summary,
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 220,
                              child: _MapFrame(records: tracking.records),
                            ),
                            const SizedBox(height: 12),
                            _PointsList(
                              records: tracking.records,
                              expand: false,
                            ),
                          ],
                        );
                      }

                      // Share the space under the summary. A tall map was
                      // leaving the points list too short to scroll.
                      return Padding(
                        padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
                        child: Column(
                          children: [
                            summary,
                            const SizedBox(height: 12),
                            Expanded(
                              child: _MapFrame(records: tracking.records),
                            ),
                            const SizedBox(height: 8),
                            Expanded(child: points),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _OrderPromptHost extends StatefulWidget {
  const _OrderPromptHost({required this.child});

  final Widget child;

  @override
  State<_OrderPromptHost> createState() => _OrderPromptHostState();
}

/// Asks for the order once the home screen exists, then again after Reset.
///
/// No screen state is stored here. The bloc decides when the prompt is open.
class _OrderPromptHostState extends State<_OrderPromptHost> {
  @override
  void initState() {
    super.initState();
    final order = context.read<OrderBloc>();
    // A trip restored after a kill is already accepted. Do not ask again.
    if (!order.state.accepted && !order.state.showPrompt) {
      order.add(const OrderPromptRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrderBloc, OrderState>(
      listenWhen: (previous, next) => next.showPrompt && !previous.showPrompt,
      listener: (context, state) => showOrderPrompt(context),
      child: widget.child,
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.tracking, required this.sync});

  final TrackingState tracking;
  final SyncState sync;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusCard(
          isTracking: tracking.isTracking,
          isOnline: sync.isOnline,
          pendingCount: sync.pendingCount,
          syncedCount: tracking.syncedCount,
          isSyncing: sync.isSyncing,
          lastSyncMessage: sync.lastSyncMessage,
          simulateOffline: sync.simulateOffline,
          onSimulateOfflineChanged: (value) {
            context.read<SyncBloc>().add(SimulateOfflineToggled(value));
          },
          onSyncNow: () {
            context.read<SyncBloc>().add(const SyncRequested());
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {
            context.read<TrackingBloc>().add(
              tracking.isTracking
                  ? const TrackingStopped()
                  : const TrackingStarted(),
            );
          },
          icon: Icon(
            tracking.isTracking ? Icons.stop_rounded : Icons.play_arrow_rounded,
          ),
          label: Text(
            tracking.isTracking ? 'Stop Tracking' : 'Start Tracking',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            context.read<TrackingBloc>().add(const TrackingReset());
            context.read<OrderBloc>().add(const OrderReset());
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reset'),
        ),
      ],
    );
  }
}

class _DriverProfile extends StatelessWidget {
  const _DriverProfile();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Aman Shah', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white,
            backgroundImage: AssetImage('assets/driver.png'),
          ),
        ],
      ),
    );
  }
}

class _MapFrame extends StatelessWidget {
  const _MapFrame({required this.records});

  final List<LocationRecord> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Live route', style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        const _RouteLegend(),
        const SizedBox(height: 8),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: LiveMap(records: records),
          ),
        ),
      ],
    );
  }
}

class _RouteLegend extends StatelessWidget {
  const _RouteLegend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _LegendItem(color: Color(0xFF0F766E), label: 'Planned route'),
        _LegendItem(color: Color(0xFF1565C0), label: 'Driven path'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _PointsList extends StatelessWidget {
  const _PointsList({required this.records, this.expand = true});

  final List<LocationRecord> records;

  /// False when this list sits in an outer scroll view (short landscape).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    const header = _PointsHeader();
    if (!expand) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 4),
          if (records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: _EmptyPoints(),
            )
          else
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              LocationTile(key: ValueKey(records[i].id), record: records[i]),
            ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 4),
        if (records.isEmpty)
          const Expanded(child: _EmptyPoints())
        else
          Expanded(
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 8),
              itemCount: records.length,
              separatorBuilder: (context, index) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final record = records[index];
                return LocationTile(key: ValueKey(record.id), record: record);
              },
            ),
          ),
      ],
    );
  }
}

class _PointsHeader extends StatelessWidget {
  const _PointsHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Recent points',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PointsScreen()),
            );
          },
          child: const Text('All'),
        ),
      ],
    );
  }
}

class _EmptyPoints extends StatelessWidget {
  const _EmptyPoints();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.route_outlined, size: 36, color: scheme.outline),
          const SizedBox(height: 8),
          Text(
            'No locations yet',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

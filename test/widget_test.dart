import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking/data/models/location_record.dart';
import 'package:tracking/ui/widgets/location_tile.dart';
import 'package:tracking/ui/widgets/status_card.dart';

void main() {
  testWidgets('status card shows tracking, counts, and syncing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusCard(
            isTracking: true,
            isOnline: false,
            pendingCount: 2,
            syncedCount: 1,
            isSyncing: true,
            lastSyncMessage: 'no connection',
          ),
        ),
      ),
    );

    expect(find.text('Tracking'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Pending: 2'), findsOneWidget);
    expect(find.text('Synced: 1'), findsOneWidget);
    expect(find.text('Syncing…'), findsOneWidget);
    expect(find.text('no connection'), findsOneWidget);
  });

  testWidgets('location tile marks pending and shows retries', (tester) async {
    final record = LocationRecord(
      id: 'tile-1',
      latitude: 28.6139,
      longitude: 77.209,
      timestamp: DateTime.utc(2026, 11, 27, 12, 30, 15),
      retryCount: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LocationTile(record: record)),
      ),
    );

    expect(find.text('28.61390, 77.20900'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.text('Retries 2'), findsOneWidget);
  });
}

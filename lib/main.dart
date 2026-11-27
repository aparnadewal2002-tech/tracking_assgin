import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/local/location_local_data_source.dart';
import 'data/remote/mock_api_client.dart';
import 'data/repositories/location_repository.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/gps_simulator.dart';
import 'logic/sync/sync_bloc.dart';
import 'logic/tracking/tracking_bloc.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final local = LocationLocalDataSource();
  await local.init();
  final simulateOffline = await local.getSimulateOffline();
  final api = MockApiClient()..simulateOffline = simulateOffline;
  final connectivity = ConnectivityService()..forceOffline = simulateOffline;
  final gps = GpsSimulator();
  final repository = LocationRepository(
    local: local,
    api: api,
    connectivity: connectivity,
  );
  runApp(
    TrackingApp(
      repository: repository,
      connectivity: connectivity,
      api: api,
      gps: gps,
    ),
  );
}

class TrackingApp extends StatelessWidget {
  const TrackingApp({
    required this.repository,
    required this.connectivity,
    required this.api,
    required this.gps,
    super.key,
  });

  final LocationRepository repository;
  final ConnectivityService connectivity;
  final MockApiClient api;
  final GpsSimulator gps;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => TrackingBloc(repository: repository, gps: gps),
        ),
        BlocProvider(
          create: (_) => SyncBloc(
            repository: repository,
            connectivity: connectivity,
            api: api,
          )..add(const SyncInitialized()),
        ),
      ],
      child: MaterialApp(
        title: 'Driver tracking',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

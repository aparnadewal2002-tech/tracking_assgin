import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/local/location_local_data_source.dart';
import 'data/remote/mock_api_client.dart';
import 'data/repositories/location_repository.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/gps_simulator.dart';
import 'logic/order/order_bloc.dart';
import 'logic/splash/splash_bloc.dart';
import 'logic/sync/sync_bloc.dart';
import 'logic/tracking/tracking_bloc.dart';
import 'ui/home_screen.dart';
import 'ui/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final local = LocationLocalDataSource();
  await local.init();
  // Online or offline follows the real connection, not a saved demo switch.
  final api = MockApiClient();
  final connectivity = ConnectivityService();
  final gps = GpsSimulator();
  final trip = await local.readTrip();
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
      tripInProgress: trip.active,
    ),
  );
}

class TrackingApp extends StatelessWidget {
  const TrackingApp({
    required this.repository,
    required this.connectivity,
    required this.api,
    required this.gps,
    required this.tripInProgress,
    super.key,
  });

  final LocationRepository repository;
  final ConnectivityService connectivity;
  final MockApiClient api;
  final GpsSimulator gps;
  final bool tripInProgress;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SplashBloc()..add(const SplashStarted())),
        BlocProvider(
          create: (_) => OrderBloc(tripInProgress: tripInProgress),
        ),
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
        theme: _theme(),
        home: BlocBuilder<SplashBloc, SplashState>(
          builder: (context, splash) {
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              child: splash.isReady
                  ? const HomeScreen(key: ValueKey('home'))
                  : const SplashScreen(key: ValueKey('splash')),
            );
          },
        ),
      ),
    );
  }
}

ThemeData _theme() {
  const seed = Color(0xFF0F766E);
  final scheme = ColorScheme.fromSeed(seedColor: seed);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    scaffoldBackgroundColor: scheme.surfaceContainerLow,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

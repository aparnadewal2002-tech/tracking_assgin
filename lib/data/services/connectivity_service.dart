import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Network status, plus a manual override for the demo switch.
///
/// [forceOffline] wins over the radio so the demo can go offline without
/// turning Wi-Fi off.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen((_) {
      unawaited(_emit());
    });
  }

  final Connectivity _connectivity;
  final StreamController<bool> _online = StreamController<bool>.broadcast();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  bool _forceOffline = false;

  bool get forceOffline => _forceOffline;

  set forceOffline(bool value) {
    if (_forceOffline == value) {
      return;
    }
    _forceOffline = value;
    unawaited(_emit());
  }

  /// False while the demo switch is on, even if the device has a network.
  Future<bool> isOnline() async {
    if (_forceOffline) {
      return false;
    }
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  Stream<bool> get onlineStream => _online.stream;

  Future<void> _emit() async {
    if (_online.isClosed) {
      return;
    }
    _online.add(await isOnline());
  }

  Future<void> dispose() async {
    await _subscription.cancel();
    await _online.close();
  }
}

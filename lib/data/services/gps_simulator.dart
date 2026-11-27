import 'dart:async';

/// One fake GPS reading.
class GpsFix {
  const GpsFix({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Timer-based GPS so the demo runs without a device location fix.
class GpsSimulator {
  final StreamController<GpsFix> _fixes = StreamController<GpsFix>.broadcast();
  Timer? _timer;
  var _step = 0;

  Stream<GpsFix> get fixes => _fixes.stream;

  /// First point is immediate so the list is not empty for three seconds.
  void start() {
    if (_timer != null) {
      return;
    }
    _emitFix();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _emitFix());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _emitFix() {
    if (_fixes.isClosed) {
      return;
    }
    // Nudge a fixed start point so each saved row is visibly different.
    _fixes.add(
      GpsFix(
        latitude: 28.6139 + (_step * 0.0004),
        longitude: 77.2090 + (_step * 0.0004),
      ),
    );
    _step++;
  }
}
